import { LightningElement, track, wire, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getRestrictedRfqConsultations from '@salesforce/apex/SupplierPortalController.getRestrictedRfqConsultations';

export default class RfqRestrictedConsultationList extends NavigationMixin(LightningElement) {
    @api detailPageName = 'RFQ_Consultation_Detail__c';

    @track searchKey = '';
    @track currentPage = 1;
    pageSize = 6;

    allConsultations = [];
    error;

    @wire(getRestrictedRfqConsultations, { searchKey: '$searchKey' })
    wiredConsultations({ error, data }) {
        if (data) {
            this.error = undefined;
            this.allConsultations = data.map((item) => {
                const created = item.rfqRecord?.CreatedDate ? new Date(item.rfqRecord.CreatedDate) : null;
                const now = new Date();
                const isNew = created ? (now - created) / (1000 * 60 * 60 * 24) <= 7 : false;
                const status = item.invitationStatus || 'Invité';
                const normalizedStatus = this.normalizeInvitationStatus(status);
                return {
                    ...item,
                    isNew,
                    isDeclined: normalizedStatus === 'declined',
                    canReply: normalizedStatus !== 'declined',
                    cardClass: this.getCardClass(status),
                    invitationPillClass: this.getInvitationPillClass(status),
                    invitationLabel: this.getInvitationLabel(status),
                    invitationDateLabel: this.formatInvitationDate(item.invitationDate)
                };
            });
            this.currentPage = 1;
        } else if (error) {
            this.error = error;
            this.allConsultations = [];
        }
    }

    get filteredConsultations() {
        if (!this.allConsultations) return [];
        return this.allConsultations;
    }

    get paginatedConsultations() {
        const start = (this.currentPage - 1) * this.pageSize;
        return this.filteredConsultations.slice(start, start + this.pageSize);
    }

    get totalCount() {
        return this.filteredConsultations.length;
    }

    get totalPages() {
        return Math.max(1, Math.ceil(this.totalCount / this.pageSize));
    }

    get hasPagination() {
        return this.totalCount > 0;
    }

    get startItem() {
        if (!this.totalCount) return 0;
        return (this.currentPage - 1) * this.pageSize + 1;
    }

    get endItem() {
        if (!this.totalCount) return 0;
        return Math.min(this.currentPage * this.pageSize, this.totalCount);
    }

    get hasPrevPage() {
        return this.currentPage > 1;
    }

    get hasNextPage() {
        return this.currentPage < this.totalPages;
    }

    get isPrevDisabled() {
        return !this.hasPrevPage;
    }

    get isNextDisabled() {
        return !this.hasNextPage;
    }

    get isEmpty() {
        return this.totalCount === 0;
    }

    handleSearch(event) {
        clearTimeout(this.searchTimeout);
        const value = event.target.value;
        this.searchTimeout = setTimeout(() => {
            this.searchKey = value;
            this.currentPage = 1;
        }, 250);
    }

    handlePrevPage() {
        if (this.hasPrevPage) {
            this.currentPage -= 1;
        }
    }

    handleNextPage() {
        if (this.hasNextPage) {
            this.currentPage += 1;
        }
    }

    getCardClass(status) {
        const normalized = this.normalizeInvitationStatus(status);
        if (normalized === 'declined') {
            return 'ao-card-closed';
        }
        return 'ao-card';
    }

    normalizeInvitationStatus(status) {
        const value = (status || '').toString().toLowerCase();
        if (value.includes('accept')) {
            return 'accepted';
        }
        if (value.includes('décl') || value.includes('decl')) {
            return 'declined';
        }
        return 'invited';
    }

    handleOpenDetail(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;

        if (this.detailPageName) {
            this[NavigationMixin.Navigate]({
                type: 'comm__namedPage',
                attributes: { name: this.detailPageName },
                state: { c__recordId: recordId }
            });
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'PurchaseOrder__c',
                actionName: 'view'
            }
        });
    }

    getInvitationPillClass(status) {
        const normalized = this.normalizeInvitationStatus(status);
        if (normalized === 'accepted') return 'badge badge-submitted';
        if (normalized === 'declined') return 'badge badge-closed';
        return 'badge badge-open';
    }

    getInvitationLabel(status) {
        const normalized = this.normalizeInvitationStatus(status);
        if (normalized === 'accepted') return '✔ Soumis';
        if (normalized === 'declined') return '🔒 Refusée';
        return '🟢 Ouvert';
    }

    formatInvitationDate(value) {
        if (!value) {
            return '';
        }

        const date = new Date(value);
        if (Number.isNaN(date.getTime())) {
            return '';
        }

        return new Intl.DateTimeFormat('fr-FR', {
            day: '2-digit',
            month: 'short',
            year: 'numeric'
        }).format(date);
    }
}