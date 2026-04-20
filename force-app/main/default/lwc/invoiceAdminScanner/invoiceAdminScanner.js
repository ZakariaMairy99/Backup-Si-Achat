import { LightningElement, api, track } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import scanInvoiceHeader from '@salesforce/apex/InvoiceScannerService.scanInvoiceHeader';
import getOrderFormDetails from '@salesforce/apex/InvoiceScannerService.getOrderFormDetails';
import createFactureAndLines from '@salesforce/apex/InvoiceScannerService.createFactureAndLines';

const COLUMNS = [
    { label: 'Produit', fieldName: 'ProductName__c', type: 'text' },
    { label: 'Quantité', fieldName: 'Quantity__c', type: 'number', editable: true },
    { label: 'Prix Unitaire HT', fieldName: 'UnitPriceHT__c', type: 'currency', editable: true },
    { label: 'Unité', fieldName: 'UnitOfMeasure__c', type: 'text' },
    { label: 'Code famille', fieldName: 'PurchaseFamilyCode__c', type: 'text' },
    { label: 'Compte général', fieldName: 'GeneralLedger__c', type: 'text' },
    { label: 'Budget', fieldName: 'Budget__c', type: 'text' },
    { label: 'Centre de coût', fieldName: 'CostCenter__c', type: 'text' }
];

export default class InvoiceAdminScanner extends NavigationMixin(LightningElement) {
    @api recordId;

    @track isLoading = false;
    @track isUploadFinished = false;
    @track isCreating = false;
    
    @track invoiceData = {
        SupplierInvoiceNumber__c: '',
        DateDepot__c: null,
        TotalAmountHT__c: null,
        TotalVATAmount__c: null,
        TotalAmountTTC__c: null,
        OrderFormTotalCostTTC__c: null,
        OrderForm__c: null
    };

    @track purchasingLines = [];
    @track draftValues = [];
    columns = COLUMNS;

    acceptedFormats = ['.pdf'];

    get scannedTtcValue() {
        return this.toNumber(this.invoiceData.TotalAmountTTC__c);
    }

    get orderTtcValue() {
        return this.toNumber(this.invoiceData.OrderFormTotalCostTTC__c);
    }

    get hasTtcMismatch() {
        if (this.scannedTtcValue === null || this.orderTtcValue === null) {
            return false;
        }
        return Math.abs(this.scannedTtcValue - this.orderTtcValue) > 0.01;
    }

    get ttcDifference() {
        if (!this.hasTtcMismatch) {
            return null;
        }
        return Math.abs(this.scannedTtcValue - this.orderTtcValue).toFixed(2);
    }

    get ttcComparisonMessage() {
        if (!this.hasTtcMismatch) {
            return '';
        }
        return `Ecart détecté entre TTC scanné (${this.scannedTtcValue}) et TTC du BC (${this.orderTtcValue}). Différence: ${this.ttcDifference}.`;
    }

    connectedCallback() {
        if (this.recordId) {
            this.isLoading = true;
            this.invoiceData.OrderForm__c = this.recordId;
            getOrderFormDetails({ orderFormId: this.recordId })
                .then(result => {
                    this.invoiceData.OrderFormTotalCostTTC__c = result.orderTotalTTC;
                    this.purchasingLines = result.purchasingLines.map(line => {
                        return { ...line }; // cloning to allow modifications later if needed
                    });
                })
                .catch(error => {
                    this.showToast('Erreur', error.body?.message || 'Erreur lors du chargement des détails du BC', 'error');
                })
                .finally(() => {
                    this.isLoading = false;
                });
        }
    }

    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        if (uploadedFiles.length > 0) {
            const documentId = uploadedFiles[0].documentId;
            this.isLoading = true;
            
            scanInvoiceHeader({ documentId: documentId })
                .then(result => {
                    this.invoiceData.SupplierInvoiceNumber__c = result.SupplierInvoiceNumber__c || '';
                    this.invoiceData.DateDepot__c = result.DateDepot__c || null;
                    this.invoiceData.TotalAmountHT__c = result.TotalAmountHT__c || null;
                    this.invoiceData.TotalVATAmount__c = result.TotalVATAmount__c || null;
                    this.invoiceData.TotalAmountTTC__c = result.TotalAmountTTC__c || null;
                    
                    this.isUploadFinished = true;
                    this.showToast('Succès', 'Données extraites du PDF avec succès.', 'success');
                    if (this.hasTtcMismatch) {
                        this.showToast('Alerte rapprochement', this.ttcComparisonMessage, 'warning');
                    }
                })
                .catch(error => {
                    this.showToast('Erreur Scan', error.body?.message || 'Impossible d\'analyser la facture', 'error');
                })
                .finally(() => {
                    this.isLoading = false;
                });
        }
    }

    handleHeaderChange(event) {
        const field = event.target.dataset.field;
        this.invoiceData[field] = event.target.value;
    }

    handleSaveLines(event) {
        // Enregistrer temporairement les drafts pour affichage dynamique
        const drafts = event.detail.draftValues;
        
        let updatedLines = [...this.purchasingLines];
        drafts.forEach(draft => {
            const index = updatedLines.findIndex(item => item.Id === draft.Id);
            if (index !== -1) {
                updatedLines[index] = { ...updatedLines[index], ...draft };
            }
        });
        
        this.purchasingLines = updatedLines;
        this.draftValues = []; // Réinitialiser le draft
    }

    handleCreate() {
        this.isLoading = true;
        this.isCreating = true;

        // Préparer les données pour les lignes
        // Fusionner des drafts non-sauvegardés s'il y en a dans le template
        let finalLines = [...this.purchasingLines];
        if (this.draftValues && this.draftValues.length > 0) {
            this.draftValues.forEach(draft => {
                const index = finalLines.findIndex(item => item.Id === draft.Id);
                if (index !== -1) finalLines[index] = { ...finalLines[index], ...draft };
            });
        }

        createFactureAndLines({ 
            invoiceData: this.invoiceData, 
            linesData: finalLines 
        })
        .then(newInvoiceId => {
            this.showToast('Succès', 'La facture a été créée avec succès', 'success');
            
            // Redirection vers le nouvel enregistrement
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: newInvoiceId,
                    objectApiName: 'Invoice__c',
                    actionName: 'view'
                }
            });
            
            this.closeAction();
        })
        .catch(error => {
            this.showToast('Erreur de Création', error.body?.message || 'Erreur lors de la création de la facture', 'error');
        })
        .finally(() => {
            this.isLoading = false;
            this.isCreating = false;
        });
    }

    handleCancel() {
        this.closeAction();
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    toNumber(value) {
        if (value === null || value === undefined || value === '') {
            return null;
        }
        const parsed = Number(value);
        return Number.isNaN(parsed) ? null : parsed;
    }
}