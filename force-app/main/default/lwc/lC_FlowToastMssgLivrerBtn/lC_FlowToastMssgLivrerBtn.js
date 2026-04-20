import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { FlowNavigationFinishEvent } from 'lightning/flowSupport';

export default class LC_FlowToastMssgLivrerBtn extends LightningElement {
    @api message = 'Opération effectuée avec succès'; // Message par défaut
    @api title = 'Succès';
    @api variant = 'success'; // success, error, warning, info
    @api autoFinish = false; // Pour fermer le flow automatiquement

    connectedCallback() {
        // 1. Lancer la notification Toast
        const toastEvent = new ShowToastEvent({
            title: this.title,
            message: this.message,
            variant: this.variant
        });
        this.dispatchEvent(toastEvent);

        // 2. (Optionnel) Fermer le Flow automatiquement après la notif
        if (this.autoFinish) {
            this.dispatchEvent(new FlowNavigationFinishEvent());
        }
    }
}