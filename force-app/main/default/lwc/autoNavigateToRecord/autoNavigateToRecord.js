import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class AutoNavigateToRecord extends NavigationMixin(LightningElement) {
    @api recordId; // The ID of the record we want to go to (Appel d'Offres)

    connectedCallback() {
        // We use a small delay to ensure the flow transaction finishes before moving
        setTimeout(() => {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.recordId,
                    actionName: 'view'
                }
            });
        }, 1000); // 1 second delay so the user sees the success message briefly
    }
}