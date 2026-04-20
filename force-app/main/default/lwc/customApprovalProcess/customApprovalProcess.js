import { LightningElement, api, wire, track } from 'lwc';
import getApprovalData from '@salesforce/apex/ApprovalHelperDesign.getApprovalData';

export default class ApprovalPath extends LightningElement {
    @api recordId;
    @track steps = [];
    @track selectedStep = null;

    get hasSteps() {
        return this.steps && this.steps.length > 0;
    }

    @wire(getApprovalData, { recordId: '$recordId' })
    wiredHistory(result) {
        if (result.data) {
            let serverSteps = result.data;

            // Handle "Draft" / No History Scenario
            if (serverSteps.length === 0) {
                this.steps = [{
                    stepId: 'dummy-start',
                    stepName: 'Pas approbation en cours',
                    actorName: 'En attente de soumission',
                    createdDate: Date.now(),
                    status: 'Brouillon',
                    pathClass: 'slds-path__item slds-is-current slds-is-active', 
                    isSelected: true,
                    isDummy: true 
                }];
                this.selectedStep = this.steps[0];
                return;
            }

            // Map Data to UI
            this.steps = serverSteps.map((step) => {
                let pathClass = 'slds-path__item';
                
                if (step.status === 'Rejeté' || step.status === 'Removed') {
                    pathClass += ' slds-is-lost'; 
                } else if (step.isCompleted) {
                    pathClass += ' slds-is-complete'; 
                } else if (step.isCurrent) {
                    pathClass += ' slds-is-current slds-is-active'; 
                } else {
                    pathClass += ' slds-is-incomplete'; 
                }

                return { ...step, pathClass, isSelected: false };
            });

            // Auto-select current step
            const currentStepIndex = this.steps.findIndex(s => s.isCurrent) !== -1 
                ? this.steps.findIndex(s => s.isCurrent) 
                : this.steps.length - 1;
                
            this.selectStep(this.steps[currentStepIndex].stepId);
        } else if (result.error) {
            this.steps = [];
        }
    }

    handleStepClick(event) {
        const stepId = event.currentTarget.dataset.id;
        this.selectStep(stepId);
    }

    selectStep(stepId) {
        this.steps = this.steps.map(step => {
            return { ...step, isSelected: step.stepId === stepId };
        });
        this.selectedStep = this.steps.find(step => step.stepId === stepId);
    }

    // --- UI HELPERS --- //

    get badgeClass() {
        if (!this.selectedStep) return 'slds-badge slds-m-left_small';
        const base = 'slds-badge slds-m-left_small';
        switch (this.selectedStep.status) {
            case 'Approuvé': return `${base} slds-theme_success`;
            case 'Rejeté': return `${base} slds-theme_error`;
            case 'En attente':  return `${base} slds-theme_warning`;
            default: return base; 
        }
    }

    get statusIconName() {
        if (!this.selectedStep) return 'utility:info';
        switch (this.selectedStep.status) {
            case 'Approuvé': return 'utility:success';
            case 'Rejeté': return 'utility:error';
            case 'En attente': return 'utility:clock';
            default: return 'utility:info';
        }
    }

    get statusVariant() {
        if (!this.selectedStep) return '';
        switch (this.selectedStep.status) {
            case 'Approuvé': return 'success';
            case 'Rejeté': return 'error';
            default: return ''; 
        }
    }
}