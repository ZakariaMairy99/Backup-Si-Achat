import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord, updateRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getWorkflowSteps from '@salesforce/apex/AOWorkflowGuideController.getWorkflowSteps';

const CIRCUMFERENCE = 2 * Math.PI * 14;

export default class AoProcessGuide extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName;
    @api progressFieldApiName = 'AO_Process_Step__c';

    @track steps = [];
    @track isCollapsed = false;
    @track _recordTypeDevName = null;
    @track isLoading = false;

    // ✅ FIX: currentStepValue doit être @track pour que l'UI re-render après updateRecord
    @track currentStepValue = null;

    recordData;
    objectInfo;

    // 1. Récupérer les informations de l'objet (Labels + RecordTypes)
    @wire(getObjectInfo, { objectApiName: '$objectApiName' })
    wiredObjectInfo({ error, data }) {
        if (data) {
            this.objectInfo = data;
            this.resolveRecordTypeDevName();
        } else if (error) {
            console.error('[Guide] ObjectInfo Error:', JSON.stringify(error));
        }
    }

    // 2. Récupérer l'enregistrement
    // ✅ FIX: layoutTypes seul — c'est suffisant et évite le problème de réactivité du getter _fields
    //         Le champ de progression est lu via getFieldValue après réception
    @wire(getRecord, {
        recordId: '$recordId',
        layoutTypes: ['Full']
    })
    wiredRecord({ error, data }) {
        if (data) {
            this.recordData = data;

            // ✅ FIX: Lecture du champ de progression — tente les deux formes possibles
            const fieldPath = `${this.objectApiName}.${this.progressFieldApiName}`;
            let val = getFieldValue(data, fieldPath);

            // Fallback: lecture directe dans fields si getFieldValue retourne undefined
            if (val === undefined || val === null) {
                try {
                    val = data.fields[this.progressFieldApiName]?.value ?? null;
                } catch(e) {
                    val = null;
                }
            }

            this.currentStepValue = val;
            console.log('[Guide] Current Step Value:', this.currentStepValue);

            this.resolveRecordTypeDevName();
        } else if (error) {
            console.error('[Guide] getRecord Error:', JSON.stringify(error));
        }
    }

    // ✅ FIX: Double lookup ID 15 + 18 caractères + fallback par developerName direct
    resolveRecordTypeDevName() {
        if (!this.recordData || !this.objectInfo) return;

        const rtId18 = this.recordData.recordTypeId;
        const rtId15 = rtId18 ? rtId18.substring(0, 15) : null;
        console.log('[Guide] rtId 18:', rtId18, '| rtId 15:', rtId15);

        if (!rtId18) {
            this._recordTypeDevName = null;
            console.log('[Guide] Pas de RecordType sur cet enregistrement');
            return;
        }

        const infos = this.objectInfo.recordTypeInfos;

        // Tentative lookup par ID 18 puis 15
        let rtInfo = infos[rtId18] || infos[rtId15];

        // ✅ FIX: Fallback — parcourir toutes les entrées si le lookup par ID échoue
        if (!rtInfo) {
            rtInfo = Object.values(infos).find(
                rt => rt.recordTypeId === rtId18 || rt.recordTypeId === rtId15
            );
        }

        this._recordTypeDevName = rtInfo?.developerName || null;
        console.log('[Guide] Resolved RecordType Name:', this._recordTypeDevName);
    }

    // 3. Récupérer les étapes de la métadonnée (Réactif au RecordType)
    @wire(getWorkflowSteps, {
        sObjectName: '$objectApiName',
        recordTypeDevName: '$_recordTypeDevName'
    })
    wiredSteps({ error, data }) {
        if (data) {
            console.log('[Guide] Steps loaded from Metadata:', data.length);
            this.steps = data;

            // Initialisation par défaut si le champ de l'objet est vide
            if (!this.currentStepValue && this.steps.length > 0) {
                this.currentStepValue = this.steps[0].Step_API_Name__c;
            }
        } else if (error) {
            console.error('[Guide] Apex wiredSteps Error:', JSON.stringify(error));
        }
    }

    /* --- Actions --- */

    toggleCollapse() {
        this.isCollapsed = !this.isCollapsed;
    }

    handleNextStep() {
        if (this.isLoading) return;

        const currentStep = this.currentStepObject;

        // Validation des champs obligatoires
        if (currentStep && currentStep.Required_Fields__c) {
            const requiredFields = currentStep.Required_Fields__c.split(',').map(f => f.trim());
            let missingLabels = [];

            requiredFields.forEach(fn => {
                let val;
                try {
                    val = getFieldValue(this.recordData, `${this.objectApiName}.${fn}`);
                    if (val === undefined) val = this.recordData?.fields[fn]?.value ?? null;
                } catch(e) {
                    val = null;
                }

                if (val === null || val === undefined || val === '') {
                    const label = this.objectInfo?.fields[fn]?.label || fn;
                    missingLabels.push(label);
                }
            });

            if (missingLabels.length > 0) {
                this.showToast('Action requise 🛑', 'Veuillez remplir ces champs : ' + missingLabels.join(', '), 'error');
                return;
            }
        }

        // Passage à l'étape suivante
        const idx = this.currentIdx;
        if (idx < this.steps.length - 1) {
            this.isLoading = true;
            const nextStepValue = this.steps[idx + 1].Step_API_Name__c;

            const fields = { Id: this.recordId };
            fields[this.progressFieldApiName] = nextStepValue;

            updateRecord({ fields })
                .then(() => {
                    // ✅ FIX: Mise à jour locale immédiate de currentStepValue
                    // sans attendre le re-wire (qui peut être lent ou mis en cache)
                    this.currentStepValue = nextStepValue;
                    this.showToast('Succès ✅', 'Étape validée avec succès !', 'success');
                })
                .catch(err => {
                    this.showToast('Erreur ❌', err.body?.message || 'Une erreur est survenue.', 'error');
                })
                .finally(() => {
                    this.isLoading = false;
                });
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    /* --- Getters pour l'UI --- */

    get currentIdx() {
        if (!this.steps.length || !this.currentStepValue) return 0;
        const i = this.steps.findIndex(s => s.Step_API_Name__c === this.currentStepValue);
        return i === -1 ? 0 : i;
    }

    get currentIndex() { return this.currentIdx + 1; }

    get totalSteps() { return this.steps.length; }

    get currentStepObject() {
        return this.steps.length ? this.steps[this.currentIdx] : null;
    }

    get currentStepLabel() {
        return this.currentStepObject ? this.currentStepObject.Step_Label__c : 'Chargement...';
    }

    get currentStepInstruction() {
        return this.currentStepObject ? this.currentStepObject.Step_Description__c : 'Veuillez patienter.';
    }

    get progressValue() {
        if (!this.steps.length) return 0;
        return Math.round(((this.currentIdx + 1) / this.steps.length) * 100);
    }

    get isNextVisible() {
        if (!this.steps.length) return false;
        const obj = this.currentStepObject;
        return this.currentIdx < this.steps.length - 1 && !(obj && obj.Is_Last_Step__c);
    }

    get cardClass() {
        return 'guide-card' + (this.isCollapsed ? ' guide-card--collapsed' : '');
    }

    get collapseIcon() { return this.isCollapsed ? 'utility:chevrondown' : 'utility:chevronup'; }

    get collapseLabel() { return this.isCollapsed ? 'Développer' : 'Réduire'; }

    get progressStyle() { return `width: ${this.progressValue}%`; }

    get ringStyle() {
        const offset = CIRCUMFERENCE - (CIRCUMFERENCE * this.progressValue / 100);
        return `stroke-dasharray: ${CIRCUMFERENCE}; stroke-dashoffset: ${offset}`;
    }

    get headerBadgeClass() { return this.isNextVisible ? 'h-badge badge-wip' : 'h-badge badge-done'; }
    get headerBadgeLabel() { return this.isNextVisible ? 'En cours' : 'Terminé'; }
    get currentStepTag() { return `Étape ${this.currentIndex} - ${this.currentStepLabel}`; }

    get enrichedSteps() {
        const idx = this.currentIdx;
        return this.steps.map((step, i) => {
            const isDone = i < idx;
            const isActive = i === idx;
            return {
                ...step,
                wrapperClass: 'step-wrapper' + (isDone ? ' step-wrapper--done' : isActive ? ' step-wrapper--active' : ''),
                trailClass: 'trail-step' + (isDone ? ' trail-step--done' : isActive ? ' trail-step--active' : ''),
                isDone,
                isActive,
                stepNumber: i + 1
            };
        });
    }
}