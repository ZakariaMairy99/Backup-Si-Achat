import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getPurchasingLines from '@salesforce/apex/PurchasingLineController.getPurchasingLines';
import deleteLine from '@salesforce/apex/PurchasingLineController.deleteLine';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import STATUS_FIELD from '@salesforce/schema/PurchaseOrder__c.Status__c';

export default class PurchasingLinesList extends NavigationMixin(LightningElement) {
    @api recordId;
    @track searchTerm = '';
    @track isModalOpen = false;
    @track lineFormData = {};
    @track editingRecordId = null;
    @track poStatus = '';
    
    wiredLinesResult;
    @track lines = [];
    @track filteredLines = [];

    @wire(getRecord, { recordId: '$recordId', fields: [STATUS_FIELD] })
    wiredPO({ error, data }) {
        if (data) {
            this.poStatus = getFieldValue(data, STATUS_FIELD);
        } else if (error) {
            console.error('Error loading PO status', error);
        }
    }

    @wire(getPurchasingLines, { purchaseOrderId: '$recordId' })
    wiredLines(result) {
        this.wiredLinesResult = result;
        if (result.data) {
            this.lines = result.data.map(line => ({
                ...line,
                // On aplatit les données pour être sûr que le HTML les voit
                displayTitle: line.Product__r ? line.Product__r.Name : line.ProductName__c,
                productBrand: line.Product__r ? line.Product__r.Marque__c : 'Hors catalogue',
                productPhoto: line.Product__r ? line.Product__r.Photo_URL__c : null,
                purchasingUnitName: line.Product__r.Unit__c ? line.Product__r.Unit__c : '-',
                familyName: line.PurchaseFamilyCode__r ? line.PurchaseFamilyCode__r.Name : 'Non définie',
                budgetName: line.Budget__r ? line.Budget__r.Name : 'Non assigné',
                costCenterName: line.CostCenter__r ? line.CostCenter__r.Name : '-'
            }));
            this.applyFilter();
        }
    }

    // Watch the edited record via LDS and refresh list when it changes
    @wire(getRecord, { recordId: '$editingRecordId', fields: ['PurchasingLine__c.Id'] })
    editWatcher({ data, error }) {
        if (data && this.editingRecordId) {
            refreshApex(this.wiredLinesResult);
            // Reset watcher so we only refresh once per edit cycle
            this.editingRecordId = null;
        }
    }

    handleSearch(event) {
        this.searchTerm = event.target.value.toLowerCase();
        this.applyFilter();
    }

    applyFilter() {
        if (!this.searchTerm) {
            this.filteredLines = this.lines;
        } else {
            this.filteredLines = this.lines.filter(line => 
                line.displayTitle.toLowerCase().includes(this.searchTerm) || 
                line.productBrand.toLowerCase().includes(this.searchTerm)
            );
        }
    }

    handleViewLine(event) {
        const lineId = event.currentTarget.dataset.id;
        const line = this.lines.find(l => l.Id === lineId);
        if (line) {
            this.lineFormData = line;
            this.isModalOpen = true;
        }
    }

    closeModal() {
        this.isModalOpen = false;
    }

    handleDeleteLine(event) {
        const lineId = event.currentTarget.dataset.id;
        if (confirm('Supprimer cette ligne ?')) {
            deleteLine({ lineId })
                .then(() => {
                    this.showToast('Succès', 'Ligne supprimée', 'success');
                    return refreshApex(this.wiredLinesResult);
                })
                .catch(error => this.showToast('Erreur', error.body.message, 'error'));
        }
    }
    // ACTION : OUVRIR LE MODAL D'ÉDITION VIA NAVIGATIONMIXIN (IN-PAGE)
    handleEditLine(event) {
        const lineId = event.currentTarget.dataset.id;
        this.editingRecordId = lineId;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: lineId,
                objectApiName: 'PurchasingLine__c',
                actionName: 'edit'
            }
        });
    }

    connectedCallback() {
        window.addEventListener('linesAdded', () => refreshApex(this.wiredLinesResult));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    get hasLines() { return this.filteredLines.length > 0; }

    get isEditable() {
        // Si le statut n'est pas encore chargé, on autorise par défaut pour éviter le blocage
        if (!this.poStatus) return true;
        return this.poStatus === 'En cours de création' || this.poStatus === 'BC En cours de création';
    }

    get isNotEditable() {
        return !this.isEditable;
    }
}