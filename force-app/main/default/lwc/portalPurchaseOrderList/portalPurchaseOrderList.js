import { LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getMyPurchaseOrders from '@salesforce/apex/SupplierPortalController.getMyPurchaseOrders';

export default class PortalPurchaseOrderList extends NavigationMixin(LightningElement) {
    @track purchaseOrders;
    @track error;
    searchKey = '';
    selectedStatus = 'all';
    selectedDate = '';
    currentPage = 1;
    pageSize = 6;
    delayTimeout;

    @wire(getMyPurchaseOrders, { searchKey: '$searchKey' })
    wiredPurchaseOrders({ error, data }) {
        if (data) {
            // Enrich each PO with computed display properties
            // Note: Salesforce wire objects are non-enumerable, so we rebuild explicitly
            this.purchaseOrders = data.map(po => {
                const total    = po.TotalCostTTC__c || 0;
                const notInv   = po.TotalTTCAmountNotInvoiced__c || 0;
                const invoiced = total - notInv;
                const pct      = total > 0 ? Math.round((invoiced / total) * 100) : 0;

                return {
                    Id                          : po.Id,
                    Name                        : po.Name,
                    CreatedDate                 : po.CreatedDate,
                    Status__c                   : po.Status__c,
                    TotalCostTTC__c             : po.TotalCostTTC__c,
                    TotalTTCAmountNotInvoiced__c: po.TotalTTCAmountNotInvoiced__c,
                    invoicingProgress           : pct,
                    progressStyle               : `width:${pct}%`,
                    statusBadgeClass            : this._statusClass(po.Status__c)
                };
            });
            this.currentPage = 1;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.purchaseOrders = undefined;
            console.error('Error loading purchase orders', error);
        }
    }

    // ── Original getters ──────────────────────────────────────
    get hasResults() {
        return this.paginatedPurchaseOrders.length > 0;
    }

    get filteredPurchaseOrders() {
        if (!this.purchaseOrders) return [];

        return this.purchaseOrders.filter(po => {
            const statusMatch = this.selectedStatus === 'all' || po.Status__c === this.selectedStatus;

            let dateMatch = true;
            if (this.selectedDate) {
                const poDate = new Date(po.CreatedDate);
                const selected = new Date(this.selectedDate);
                dateMatch = poDate >= selected;
            }

            return statusMatch && dateMatch;
        });
    }

    get paginatedPurchaseOrders() {
        const start = (this.currentPage - 1) * this.pageSize;
        return this.filteredPurchaseOrders.slice(start, start + this.pageSize);
    }

    get filteredCount() {
        return this.filteredPurchaseOrders.length;
    }

    get totalPages() {
        const total = Math.ceil(this.filteredCount / this.pageSize);
        return total > 0 ? total : 1;
    }

    get canGoPrevious() {
        return this.currentPage > 1;
    }

    get canGoNext() {
        return this.currentPage < this.totalPages;
    }

    get isPrevDisabled() {
        return !this.canGoPrevious;
    }

    get isNextDisabled() {
        return !this.canGoNext;
    }

    get startItem() {
        if (this.filteredCount === 0) return 0;
        return (this.currentPage - 1) * this.pageSize + 1;
    }

    get endItem() {
        if (this.filteredCount === 0) return 0;
        return Math.min(this.currentPage * this.pageSize, this.filteredCount);
    }

    get statusOptions() {
        const options = [
            { label: 'Tous les statuts', value: 'all' },
            { label: 'Envoye', value: 'Envoyé' },
            { label: 'Receptionne', value: 'Réceptionné' },
            { label: 'Partiellement receptionne', value: 'Partiellement Réceptionné' },
            { label: 'Paye', value: 'Payé' },
            { label: 'Annule', value: 'Annulé' }
        ];

        return options.map(opt => ({
            ...opt,
            selected: opt.value === this.selectedStatus
        }));
    }

    // ── KPI getters (new — display only) ─────────────────────
    get totalCount() {
        return this.purchaseOrders ? this.purchaseOrders.length : 0;
    }

    get pendingCount() {
        return this._countByStatus('Envoyé');
    }

    get inProgressCount() {
        return this._countByStatus('Partiellement Réceptionné');
    }

    get invoicedCount() {
        return this._countByStatus('Payé');
    }

    // ── Original handlers (unchanged) ─────────────────────────
    handleSearch(event) {
        window.clearTimeout(this.delayTimeout);
        const searchKey = event.target.value;
        this.delayTimeout = setTimeout(() => {
            this.searchKey = searchKey;
            this.currentPage = 1;
        }, 300);
    }

    handleStatusFilter(event) {
        this.selectedStatus = event.detail?.value || event.target.value;
        this.currentPage = 1;
    }

    handleDateFilter(event) {
        this.selectedDate = event.target.value;
        this.currentPage = 1;
    }

    handleClearFilters() {
        this.selectedStatus = 'all';
        this.selectedDate = '';
        this.currentPage = 1;
    }

    handlePreviousPage() {
        if (this.canGoPrevious) {
            this.currentPage -= 1;
        }
    }

    handleNextPage() {
        if (this.canGoNext) {
            this.currentPage += 1;
        }
    }

    handleViewDetails(event) {
        const poId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: {
                name: 'OrderForm_Detail__c'
            },
            state: {
                recordId: poId
            }
        });
    }

    // ── Private helpers ───────────────────────────────────────
    _countByStatus(status) {
        if (!this.purchaseOrders) return 0;
        return this.purchaseOrders.filter(po => po.Status__c === status).length;
    }

    _statusClass(status) {
        const map = {
            'Envoyé'                  : 'status-badge status-badge--envoye',
            'Réceptionné'             : 'status-badge status-badge--receptionne',
            'Partiellement Réceptionné': 'status-badge status-badge--partiel',
            'Annulé'                  : 'status-badge status-badge--annule',
            'Payé'                    : 'status-badge status-badge--paye',
        };
        return map[status] || 'status-badge status-badge--default';
    }
}