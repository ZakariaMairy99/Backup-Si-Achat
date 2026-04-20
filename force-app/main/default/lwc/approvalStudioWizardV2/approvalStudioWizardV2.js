import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAvailableObjects from '@salesforce/apex/ApprovalStudioWizardControllerV2.getAvailableObjects';
import getObjectFields from '@salesforce/apex/ApprovalStudioWizardControllerV2.getObjectFields';
import getRecordTypes from '@salesforce/apex/ApprovalStudioWizardControllerV2.getRecordTypes';
import saveWizardConfiguration from '@salesforce/apex/ApprovalStudioWizardControllerV2.saveWizardConfiguration';

export default class ApprovalStudioWizardV2 extends LightningElement {
    @track currentStep = '1';
    @track isLoading = false;

    // Step 1
    @track selectedObject = '';
    @track selectedRecordType = '';
    @track selectedAmountField = '';
    @track selectedCountryField = '';
    @track selectedCostCenterField = '';
    @track countryCode = 'MA';
    @track hasChildLines = false;
    @track childLineObjectApi = '';
    @track childLookupToParent = '';
    @track childCostCenterField = '';
    @track childFamilyCodeField = '';

    @track objectOptions = [];
    @track fieldOptions = [];
    @track recordTypeOptions = [];

    // Step 2
    @track sequenceRows = [{ key: 'seq-1', roleName: '', order: 1 }];

    // Step 3
    @track matrixRules = [
        {
            key: 'rule-1',
            roleName: '',
            minAmount: '',
            maxAmount: '',
            costCenterCode: '',
            approvalUserId: '',
            groupDeveloperName: '',
            delegatedUserId: '',
            delegatedGroupDeveloperName: '',
            isObservator: false
        }
    ];

    _rowCounter = 1;

    @wire(getAvailableObjects)
    wiredObjects({ data, error }) {
        if (data) {
            this.objectOptions = data.map((item) => ({ label: item.label, value: item.value }));
        } else if (error) {
            this.showToast('Erreur', this.parseError(error), 'error');
        }
    }

    get isStep1() {
        return this.currentStep === '1';
    }

    get isStep2() {
        return this.currentStep === '2';
    }

    get isStep3() {
        return this.currentStep === '3';
    }

    get isFirstStep() {
        return this.currentStep === '1';
    }

    get nextButtonLabel() {
        return this.currentStep === '3' ? 'Enregistrer' : 'Suivant';
    }

    handleInputChange(event) {
        const { name, value } = event.target;
        this[name] = value;
    }

    handleToggleChange(event) {
        this.hasChildLines = event.target.checked;
    }

    async handleObjectChange(event) {
        this.selectedObject = event.detail.value;
        this.selectedRecordType = '';
        this.selectedAmountField = '';
        this.selectedCountryField = '';
        this.selectedCostCenterField = '';
        this.fieldOptions = [];
        this.recordTypeOptions = [];

        if (!this.selectedObject) {
            return;
        }

        try {
            const [fields, recordTypes] = await Promise.all([
                getObjectFields({ objectApiName: this.selectedObject }),
                getRecordTypes({ objectApiName: this.selectedObject })
            ]);
            this.fieldOptions = fields.map((item) => ({ label: item.label, value: item.value }));
            this.recordTypeOptions = recordTypes.map((item) => ({ label: item.label, value: item.value }));
        } catch (error) {
            this.showToast('Erreur', this.parseError(error), 'error');
        }
    }

    addSequenceRow() {
        this._rowCounter += 1;
        this.sequenceRows = [
            ...this.sequenceRows,
            { key: `seq-${this._rowCounter}`, roleName: '', order: this.sequenceRows.length + 1 }
        ];
    }

    removeSequenceRow(event) {
        const index = Number(event.currentTarget.dataset.index);
        this.sequenceRows = this.sequenceRows.filter((_, i) => i !== index);
        if (!this.sequenceRows.length) {
            this.addSequenceRow();
        }
    }

    handleSequenceChange(event) {
        const index = Number(event.target.dataset.index);
        const field = event.target.dataset.field;
        const value = event.target.value;
        this.sequenceRows = this.sequenceRows.map((row, i) => (i === index ? { ...row, [field]: value } : row));
    }

    addRuleRow() {
        this._rowCounter += 1;
        this.matrixRules = [
            ...this.matrixRules,
            {
                key: `rule-${this._rowCounter}`,
                roleName: '',
                minAmount: '',
                maxAmount: '',
                costCenterCode: '',
                approvalUserId: '',
                groupDeveloperName: '',
                delegatedUserId: '',
                delegatedGroupDeveloperName: '',
                isObservator: false
            }
        ];
    }

    removeRuleRow(event) {
        const index = Number(event.currentTarget.dataset.index);
        this.matrixRules = this.matrixRules.filter((_, i) => i !== index);
        if (!this.matrixRules.length) {
            this.addRuleRow();
        }
    }

    handleRuleChange(event) {
        const index = Number(event.target.dataset.index);
        const field = event.target.dataset.field;
        const value = event.target.value;
        this.matrixRules = this.matrixRules.map((rule, i) => (i === index ? { ...rule, [field]: value } : rule));
    }

    handleRuleCheckboxChange(event) {
        const index = Number(event.target.dataset.index);
        const field = event.target.dataset.field;
        const value = event.target.checked;
        this.matrixRules = this.matrixRules.map((rule, i) => (i === index ? { ...rule, [field]: value } : rule));
    }

    handlePrevious() {
        const stepNum = Number(this.currentStep);
        if (stepNum > 1) {
            this.currentStep = String(stepNum - 1);
        }
    }

    async handleNextOrSave() {
        if (this.currentStep !== '3') {
            if (!this.validateCurrentStep()) {
                return;
            }
            this.currentStep = String(Number(this.currentStep) + 1);
            return;
        }
        await this.saveConfiguration();
    }

    validateCurrentStep() {
        if (this.currentStep === '1') {
            if (!this.selectedObject || !this.selectedAmountField) {
                this.showToast('Erreur', 'Veuillez renseigner l’objet et le champ montant.', 'error');
                return false;
            }
        }
        if (this.currentStep === '2') {
            const validRows = this.sequenceRows.filter((row) => row.roleName && row.order !== '' && row.order !== null);
            if (!validRows.length) {
                this.showToast('Erreur', 'Ajoutez au moins un rôle avec un ordre.', 'error');
                return false;
            }
        }
        return true;
    }

    async saveConfiguration() {
        this.isLoading = true;
        try {
            const sequenceRows = this.sequenceRows
                .filter((row) => row.roleName && row.order !== '' && row.order !== null)
                .map((row) => ({
                    roleName: row.roleName.trim(),
                    order: Number(row.order)
                }));

            const matrixRulesPayload = this.matrixRules
                .filter((rule) => rule.roleName)
                .map((rule) => ({
                    Object__c: this.selectedObject,
                    Country__c: this.countryCode || 'MA',
                    RecordTypeDevelopperName__c: this.selectedRecordType || '',
                    Role__c: this.toNullIfEmpty(rule.roleName),
                    MinAmount__c: this.toNumberOrNull(rule.minAmount),
                    MaxAmount__c: this.toNumberOrNull(rule.maxAmount),
                    CostCenterCode__c: this.toNullIfEmpty(rule.costCenterCode),
                    Approval__c: this.toNullIfEmpty(rule.approvalUserId),
                    Group__c: this.toNullIfEmpty(rule.groupDeveloperName),
                    DelegatedUser__c: this.toNullIfEmpty(rule.delegatedUserId),
                    DelegatedGroup__c: this.toNullIfEmpty(rule.delegatedGroupDeveloperName),
                    IsObservator__c: !!rule.isObservator
                }));

            const configData = {
                objectApiName: this.selectedObject,
                recordTypeName: this.selectedRecordType || '',
                amountFieldApiName: this.selectedAmountField,
                countryFieldApiName: this.toNullIfEmpty(this.selectedCountryField),
                costCenterFieldApiName: this.toNullIfEmpty(this.selectedCostCenterField),
                country: this.countryCode || 'MA',
                hasChildLines: this.hasChildLines,
                childLineObjectApi: this.toNullIfEmpty(this.childLineObjectApi),
                childLookupToParent: this.toNullIfEmpty(this.childLookupToParent),
                childCostCenterField: this.toNullIfEmpty(this.childCostCenterField),
                childFamilyCodeField: this.toNullIfEmpty(this.childFamilyCodeField),
                recordTypeFieldPath: 'RecordType.DeveloperName',
                sequenceRows
            };

            const deploymentJobId = await saveWizardConfiguration({
                configData,
                matrixRules: matrixRulesPayload
            });

            this.showToast(
                'Succès',
                `Configuration enregistrée. Job de déploiement: ${deploymentJobId}`,
                'success'
            );
        } catch (error) {
            this.showToast('Erreur', this.parseError(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    toNullIfEmpty(value) {
        return value && String(value).trim() ? String(value).trim() : null;
    }

    toNumberOrNull(value) {
        if (value === null || value === undefined || value === '') {
            return null;
        }
        const parsed = Number(value);
        return Number.isNaN(parsed) ? null : parsed;
    }

    parseError(error) {
        if (!error) {
            return 'Erreur inconnue';
        }
        if (Array.isArray(error.body)) {
            return error.body.map((e) => e.message).join(', ');
        }
        if (error.body && error.body.message) {
            return error.body.message;
        }
        return error.message || 'Erreur inconnue';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}