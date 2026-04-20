/*import { LightningElement, wire, track } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import getSubmissionDetails from '@salesforce/apex/SupplierPortalController.getSubmissionDetails';

export default class PortalSubmissionDetail extends NavigationMixin(LightningElement) {
    @track recordId;
    @track submission;
    @track error;
    @track isLoading = false;

    @wire(CurrentPageReference)
    getStateParameters(pageRef) {
        if (pageRef && pageRef.state) {
            // Récupère l'ID de la soumission depuis le state (?recordId=...)
            this.recordId = pageRef.state.recordId;
            console.log('ID reçu :', this.recordId);
            if (this.recordId) {
                this.loadSubmissionData();
            }
        }
    }

    loadSubmissionData() {
        this.isLoading = true;
        getSubmissionDetails({ submissionId: this.recordId })
            .then(result => {
                this.submission = result;
                this.error = undefined;
                this.isLoading = false;
            })
            .catch(error => {
                this.error = error;
                this.submission = undefined;
                this.isLoading = false;
                console.error('Error fetching submission details:', error);
            });
    }

    get submissionName() {
        return this.submission ? this.submission.Name : '';
    }

    handleBack() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Soumission__c',
                actionName: 'list'
            }
        });
    }
}*/
import { LightningElement, wire, track } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import getSubmissionDetails from '@salesforce/apex/SupplierPortalController.getSubmissionDetails';

export default class PortalSubmissionDetail extends NavigationMixin(LightningElement) {
    @track recordId;
    @track submission;
    @track error;
    @track isLoading = false;

    // ── Wire + chargement ─────────────────────────────────────
    @wire(CurrentPageReference)
    getStateParameters(pageRef) {
        if (pageRef && pageRef.state) {
            this.recordId = pageRef.state.recordId;
            if (this.recordId) {
                this.loadSubmissionData();
            }
        }
    }

    loadSubmissionData() {
        this.isLoading = true;
        getSubmissionDetails({ submissionId: this.recordId })
            .then(result => {
                this.submission = result;
                this.error = undefined;
                this.isLoading = false;
            })
            .catch(error => {
                this.error = error;
                this.submission = undefined;
                this.isLoading = false;
                console.error('Error fetching submission details:', error);
            });
    }

    get submissionName() {
        return this.submission ? this.submission.Name : '';
    }

    handleBack() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Soumission__c',
                actionName: 'list'
            }
        });
    }

    // ── Logic de Statut et Progression ─────────────────────────

    /** Classe CSS du badge statut */
    get statusBadgeClass() {
        const map = {
            'Brouillon'   : 'badge b-draft',
            'Soumis'      : 'badge b-soumise',
            'Disqualifié' : 'badge b-disq',
            'Retenu'      : 'badge b-ret',
            'Non Retenu'  : 'badge b-nonret',
        };
        return map[this.submission?.Statut__c] || 'badge b-soumise';
    }

    /**
     * Calcul de l'étape actuelle (0 à 5)
     * Brouillon = 0
     * Soumis = 2 (soit 40%)
     * Fin de processus (Disqualifié, Non Retenu, Retenu) = 5 (soit 100%)
     */
    get currentStep() {
        const status = this.submission?.Statut__c;
        
        if (status === 'Brouillon') return 0;
        if (status === 'Soumis') return 2;
        
        // Tous les statuts de fin de processus passent à l'étape 5
        const finalStatuses = ['Disqualifié', 'Non Retenu', 'Retenu'];
        if (finalStatuses.includes(status)) {
            return 5;
        }
        
        return 0; // Valeur par défaut
    }

    /** Nombre total d'étapes */
    get totalSteps() {
        return 5;
    }

    /** Affichage "X/5" */
    get currentStepDisplay() {
        return `${this.currentStep}/${this.totalSteps}`;
    }

    /** Pourcentage (0%, 40%, 100%) */
    get progressPercent() {
        return Math.round((this.currentStep / this.totalSteps) * 100);
    }

    /** Style inline pour la barre */
    get progressBarStyle() {
        return `width:${this.progressPercent}%`;
    }
}