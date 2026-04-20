import { LightningElement } from 'lwc';
import Id from '@salesforce/user/Id';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class UserProfileWrapper extends LightningElement {
    userId = Id;

    handleSuccess() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Succès',
                message: 'Profil mis à jour avec succès.',
                variant: 'success'
            })
        );
    }
}