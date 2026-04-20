import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createNewBudgetRevision from '@salesforce/apex/ApprovalProcessActionsController.createNewBudgetRevision';

export default class BudgetCreateRevision extends NavigationMixin(LightningElement) {
    @api recordId;
    _isExecuting = false;

    // This is the standard method for Headless Actions
    @api invoke() {
        if (this._isExecuting) {
            return;
        }
        this._isExecuting = true;
        this.handleClone();
    }

    handleClone() {
        createNewBudgetRevision({ budgetId: this.recordId })
            .then((newRecordId) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Succès',
                        message: 'Nouvelle révision créée. Veuillez la modifier et la soumettre.',
                        variant: 'success'
                    })
                );

                // Immediate redirection to the new record
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: newRecordId,
                        actionName: 'view'
                    }
                });
            })
            .catch((error) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Erreur lors de la révision',
                        message: error.body.message,
                        variant: 'error'
                    })
                );
            })
            .finally(() => {
                this._isExecuting = false;
            });
    }
}