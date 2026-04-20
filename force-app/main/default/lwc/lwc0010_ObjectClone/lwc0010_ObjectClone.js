import { LightningElement, api, track } from 'lwc';
import getObjectClone from '@salesforce/apex/CloneObjectController.getFieldsBySet';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

export default class Lwc0010_ObjectClone extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectParent;
    @api ObjectChild;
    
    // Track loading state
    @track isLoading = false;

    handleClick() {
        // Prevent double clicks
        if (this.isLoading) return;

        // 1. Start Loading (Shows Spinner, Disables Buttons)
        this.isLoading = true;

        getObjectClone({ 
            objectParent: this.objectParent, 
            ObjectChild: this.ObjectChild, 
            recordId: this.recordId 
        })
        .then(result => {
            let newRecordId = result;

            // Success Toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Succès',
                    message: 'Clonage réussi !',
                    variant: 'success',
                })
            );

            // Navigate to new record
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: newRecordId,
                    actionName: 'view'
                }
            });

            // Close Modal
            this.closeAuraModal();
        })
        .catch(error => {
            console.error(error);
            let msg = 'Erreur inconnue';
            
            if (error.body && error.body.pageErrors && error.body.pageErrors.length > 0) {
                msg = error.body.pageErrors[0].message;
            } else if (error.body && error.body.message) {
                msg = error.body.message;
            }

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Erreur',
                    message: msg,
                    variant: 'error',
                    mode: 'sticky'
                })
            );
            
            // Close modal on error too
            this.closeAuraModal();
        })
        .finally(() => {
            // 2. Stop Loading
            this.isLoading = false; 
        });
    }

    closeAuraModal() {
        const closeEvent = new CustomEvent('closequickactionmodal');
        this.dispatchEvent(closeEvent);
    }
}