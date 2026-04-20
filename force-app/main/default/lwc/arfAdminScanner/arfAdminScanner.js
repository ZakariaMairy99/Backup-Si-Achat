import { LightningElement, api, track, wire } from 'lwc';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import scanDocumentLWC from '@salesforce/apex/ARFScannerService.scanDocumentLWC';
import updateARFRecordLWC from '@salesforce/apex/ARFScannerService.updateARFRecordLWC';
import getLatestPdfId from '@salesforce/apex/ARFScannerService.getLatestPdfId';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class ArfAdminScanner extends LightningElement {
    @api recordId;
    @track isLoading = false;
    @track scannedData = null;
    pdfId;

    @wire(getLatestPdfId, { recordId: '$recordId' })
    wiredPdf({ error, data }) {
        if (data) {
            this.pdfId = data;
        } else if (error) {
            console.error('Error fetching PDF ID', error);
        }
    }

    get pdfUrl() {
        if (this.pdfId) {
            return `/sfc/servlet.shepherd/document/download/${this.pdfId}#toolbar=0&navpanes=0&scrollbar=0`;
        }
        return null;
    }

    handleScan() {
        this.isLoading = true;
        this.scannedData = null;

        scanDocumentLWC({ recordId: this.recordId })
            .then(result => {
                if (result) {
                    try {
                        this.scannedData = JSON.parse(result);
                        if (!this.scannedData) {
                            throw new Error('Données vides reçues');
                        }
                    } catch (e) {
                         this.dispatchEvent(new ShowToastEvent({
                            title: 'Erreur',
                            message: 'Erreur lors du parsing JSON : ' + e.message,
                            variant: 'error'
                        }));
                    }
                }
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Erreur',
                    message: error.body ? error.body.message : error.message,
                    variant: 'error'
                }));
                this.closeAction();
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleFieldChange(event) {
        if (!this.scannedData) return;
        const fieldName = event.target.name;
        const value = event.target.value;
        this.scannedData[fieldName] = value;

        // Synchronisation automatique : Date début suit Date d'Édition
        if (fieldName === 'DateEdition__c') {
            this.scannedData.DateDebut__c = value;
            // Forcer le rafraîchissement si nécessaire (track devrait suffire)
            this.scannedData = { ...this.scannedData };
        }
    }

    handleCheckboxChange(event) {
        if (!this.scannedData) return;
        const fieldName = event.target.name;
        this.scannedData[fieldName] = event.target.checked;
    }

    async handleSave() {
        if (!this.scannedData) return;
        this.isLoading = true;

        try {
            await updateARFRecordLWC({ recordId: this.recordId, data: this.scannedData });
            
            this.dispatchEvent(new ShowToastEvent({
                title: 'Succès',
                message: 'Enregistrement ARF mis à jour avec succès.',
                variant: 'success'
            }));

            // Rafraîchir la vue standard Salesforce proprement
            await notifyRecordUpdateAvailable([{recordId: this.recordId}]);
            this.closeAction();

        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur',
                message: error.body ? error.body.message : error.message,
                variant: 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}