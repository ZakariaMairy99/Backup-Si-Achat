import { LightningElement, api } from 'lwc';
import scanWithAgentforce from '@salesforce/apex/ARFAgentScannerService.scanWithAgentforce';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';

export default class ArfAgentScanner extends LightningElement {
    @api recordId;
    isScanning = false;

    connectedCallback() {
        this.startScan();
    }

    async startScan() {
        this.isScanning = true;
        try {
            // Appel de la méthode Apex
            await scanWithAgentforce({ recordId: this.recordId });

            // Notification de succès
            this.dispatchEvent(new ShowToastEvent({
                title: 'Succès',
                message: 'Le document a été analysé et les données mises à jour.',
                variant: 'success'
            }));

            // Rafraîchir les données de l'enregistrement sans recharger la page
            await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);

            // Fermer la modale
            this.dispatchEvent(new CloseActionScreenEvent());

        } catch (error) {
            // Gestion des erreurs
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur lors du scan',
                message: error.body ? error.body.message : error.message,
                variant: 'error',
                mode: 'sticky'
            }));
            
            // On laisse la modale ouverte en cas d'erreur pour que l'utilisateur puisse lire le message
            // Mais on pourrait aussi la fermer si souhaité : this.dispatchEvent(new CloseActionScreenEvent());
        } finally {
            this.isScanning = false;
        }
    }
}