import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

export default class Ligneachatcatalogue extends NavigationMixin(LightningElement) {
    @api recordId;       
    @api parentRecordId; 
    @api parentFieldName;
    @api isLocked = false;
    @api isLocked2 = false;
    @api techLocked = false;

    @track lines = [];
    @track filteredLines = [];
    @track searchTerm = '';
    @track isLoading = false; 

    isModalOpen = false;
    lineFormData = {};
    editingRecordId = null;
    get effectiveId() {
        return this.recordId || this.parentRecordId;
    }

    get locked() {
        return !!this.techLocked || !!this.isLocked || !!this.isLocked2;
    }
    connectedCallback() {
        console.log('LWC Connected - recordId:', this.recordId);
        console.log('LWC Connected - parentRecordId:', this.parentRecordId);
        console.log('LWC Connected - recordIdd:', this.recordIdd);
        console.log('LWC Connected - effectiveId:', this.effectiveId);
        this.filteredLines = this.lines;
    }

    handleSearch(event) {
        this.searchTerm = (event.target.value || '').toLowerCase();
        this.applyFilter();
    }

    applyFilter() {
        if (!this.searchTerm) {
            this.filteredLines = this.lines;
        } else {
            const k = this.searchTerm;
            this.filteredLines = this.lines.filter(l =>
                (l.displayTitle || '').toLowerCase().includes(k) ||
                (l.subTitle || '').toLowerCase().includes(k) ||
                (l.familyName || '').toLowerCase().includes(k)
            );
        }
    }

    get hasLines() {
        return this.filteredLines && this.filteredLines.length > 0;
    }

    handleDeleteLine(event) {
        if (this.locked) return;
        const lineId = event.currentTarget.dataset.id;
        if (!lineId) return;
        this.showToast('Information', 'La suppression est désactivée (contrôleur supprimé).', 'info');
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

    handleEditLine(event) {
        if (this.locked) return;
        const lineId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: lineId,
                objectApiName: 'PurchasingLine__c',
                actionName: 'edit'
            }
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    reduceError(e) {
        return e?.body?.message || e?.message || 'Une erreur inconnue est survenue';
    }
}