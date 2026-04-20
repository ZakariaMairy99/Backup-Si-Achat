import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getMyInvoices      from '@salesforce/apex/SupplierPortalController.getMyInvoices';
import getInvoiceKpis     from '@salesforce/apex/SupplierPortalController.getInvoiceKpis';
import getInvoiceDetails  from '@salesforce/apex/SupplierPortalController.getInvoiceDetails';

export default class SupplierInvoices extends LightningElement {

    /* ─── Public API ────────────────────────── */
    @api title = 'Mes Factures';

    /* ─── Data ──────────────────────────────── */
    @track invoices         = [];
    @track filteredInvoices = [];
    @track kpis             = {};
    @track selectedInvoice  = null;

    /* ─── UI State ──────────────────────────── */
    @track isLoading      = false;
    @track isKpiLoading   = false;
    @track isPanelLoading = false;
    @track hasError       = false;
    @track errorMessage   = '';

    /* ─── Panel ─────────────────────────────── */
    @track isPanelOpen = false;

    /* ─── Filters ───────────────────────────── */
    @track searchKey    = '';
    @track statusFilter = '';
    currentPage = 1;
    pageSize = 10;
    _searchTimeout;

    /* ─── Status options (valeurs picklist réelles de Invoice__c.Status__c) ── */
    statusOptions = [
        { value: 'En cours de création',   label: 'En cours de création'   },
        { value: 'En cours de validation', label: 'En cours de validation'  },
        { value: 'Validée',                label: 'Validée'                 },
        { value: 'Scannée',                label: 'Scannée'                 },
        { value: 'Rejetée',                label: 'Rejetée'                 },
        { value: 'Annulée',                label: 'Annulée'                 },
    ];

    /* ═══════════════════════════════════════════
       LIFECYCLE
    ═══════════════════════════════════════════ */
    connectedCallback() {
        this.loadKpis();
        this.loadInvoices();
    }

    /* ═══════════════════════════════════════════
       DATA LOADING
    ═══════════════════════════════════════════ */
    loadKpis() {
        this.isKpiLoading = true;
        getInvoiceKpis()
            .then(data => {
                this.kpis = {
                    ...data,
                    montantTotalFormatted    : this.formatCurrency(data.montantTotal),
                    montantEnCoursFormatted  : this.formatCurrency(data.montantEnCours),
                    montantValideeFormatted  : this.formatCurrency(data.montantValidees),
                };
                this.isKpiLoading = false;
            })
            .catch(() => {
                this.kpis = {
                    total: 0, enCours: 0, validees: 0, rejetees: 0,
                    montantTotalFormatted: '—',
                    montantEnCoursFormatted: '—',
                    montantValideeFormatted: '—'
                };
                this.isKpiLoading = false;
            });
    }

    loadInvoices() {
        this.isLoading = true;
        this.hasError  = false;

        getMyInvoices({ searchKey: this.searchKey, statusFilter: this.statusFilter })
            .then(data => {
                this.invoices  = data.map(inv => this.enrichInvoice(inv));
                this.applyFilters();
                this.currentPage = 1;
                this.isLoading = false;
            })
            .catch(error => {
                this.hasError     = true;
                this.errorMessage = error?.body?.message || 'Erreur lors du chargement des factures.';
                this.isLoading    = false;
            });
    }

    /* ─── Enrich invoice with computed display props ─── */
    enrichInvoice(inv) {
        const status = inv.Status__c || '';
        return {
            ...inv,
            bcName               : inv.OrderForm__r ? inv.OrderForm__r.Name : '—',
            contactName          : inv.SupplierContact__r ? inv.SupplierContact__r.Name : '',
            supplierInvoiceNum   : inv.SupplierInvoiceNumber__c || '—',
            formattedDate        : this.formatDate(inv.DateDepot__c || inv.BasicInvoiceDate__c || inv.InvoiceDate__c),
            formattedInvoiceDate : this.formatDate(inv.InvoiceDate__c),
            formattedBasicDate   : this.formatDate(inv.BasicInvoiceDate__c),
            formattedHT          : this.formatCurrency(inv.TotalAmountHT__c),
            formattedTTC         : this.formatCurrency(inv.TotalAmountTTC__c),
            formattedVAT         : this.formatCurrency(inv.TotalVATAmount__c),       // champ réel
            formattedToPay       : this.formatCurrency(inv.TTCAmountToPay__c),
            formattedRemaining   : this.formatCurrency(inv.OrderFormAmountNotInvoicedYet__c),
            badgeClass           : this.getBadgeClass(status),
            dotStyle             : this.getDotStyle(status),
            /* timeline */
            ...this.buildTimeline(status),
        };
    }

    /* ─── Build timeline based on real Status__c values ─── */
    buildTimeline(status) {
        // Statuts picklist réels : En cours de création | En cours de validation | Validée | Scannée | Rejetée | Annulée
        const isValidated  = status === 'Validée';
        const isScanned    = status === 'Scannée';
        const isRejected   = status === 'Rejetée' || status === 'Annulée';
        const isInProgress = status === 'En cours de validation';
        const isCreation   = status === 'En cours de création';

        // Step 2 = Validation
        const step2Done   = isValidated || isScanned;
        const step2Active = isInProgress;

        // Step 3 = Scanné / Finalisé
        const step3Done   = isScanned;

        return {
            tlStep2Done   : step2Done,
            tlStep2Active : step2Active,
            tlStep3Done   : step3Done,
            tlStep2Class  : isRejected  ? 'tl-dot tl-rejected'
                          : step2Done   ? 'tl-dot tl-done'
                          : step2Active ? 'tl-dot tl-active'
                          : 'tl-dot tl-pending',
            tlLine2Class  : step2Done ? 'tl-line tl-line-done' : 'tl-line tl-line-pending',
            tlStep3Class  : step3Done ? 'tl-dot tl-done' : 'tl-dot tl-pending',
            tlStep2Meta   : isRejected  ? (status === 'Annulée' ? 'Annulée' : 'Rejetée')
                          : step2Done   ? 'Validée'
                          : step2Active ? 'En cours…'
                          : 'En attente',
            tlStep3Meta   : step3Done ? 'Scannée et finalisée' : 'En attente',
            tlTitle2Class : isRejected ? 'tl-title tl-title-muted' : 'tl-title',
            tlTitle3Class : step3Done  ? 'tl-title' : 'tl-title tl-title-muted',
        };
    }

    /* ═══════════════════════════════════════════
       FILTERING (client-side)
    ═══════════════════════════════════════════ */
    applyFilters() {
        this.filteredInvoices = [...this.invoices];

        if (this.currentPage > this.totalPages) {
            this.currentPage = this.totalPages;
        }
    }

    /* ═══════════════════════════════════════════
       EVENT HANDLERS
    ═══════════════════════════════════════════ */
    handleSearch(event) {
        this.searchKey = event.target.value;
        clearTimeout(this._searchTimeout);
        this._searchTimeout = setTimeout(() => {
            this.currentPage = 1;
            this.loadInvoices();
            this.loadKpis();
        }, 350);
    }

    handleStatusFilter(event) {
        this.statusFilter = event.target.value;
        this.currentPage = 1;
        this.loadInvoices();
    }

    handleRefresh() {
        this.searchKey    = '';
        this.statusFilter = '';
        this.currentPage  = 1;
        this.loadKpis();
        this.loadInvoices();
    }

    handlePreviousPage() {
        if (this.currentPage > 1) {
            this.currentPage -= 1;
        }
    }

    handleNextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage += 1;
        }
    }

    handleRowClick(event) {
        const id = event.currentTarget.dataset.id;
        this.openPanel(id);
    }

    handleViewDetail(event) {
        event.stopPropagation();
        const id = event.currentTarget.dataset.id;
        this.openPanel(id);
    }

    openPanel(id) {
        this.isPanelOpen   = true;
        this.isPanelLoading = true;
        this.selectedInvoice = null;

        getInvoiceDetails({ invoiceId: id })
            .then(data => {
                this.selectedInvoice = this.enrichInvoice(data);
                this.isPanelLoading  = false;
            })
            .catch(error => {
                this.isPanelLoading = false;
                this.showToast('Erreur', error?.body?.message || 'Impossible de charger le détail.', 'error');
            });
    }

    closePanel() {
        this.isPanelOpen     = false;
        this.selectedInvoice = null;
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    /* ═══════════════════════════════════════════
       COMPUTED GETTERS
    ═══════════════════════════════════════════ */
    get hasInvoices() { return this.filteredInvoices.length > 0; }

    get filteredCount() {
        return this.filteredInvoices.length;
    }

    get totalPages() {
        const total = Math.ceil(this.filteredCount / this.pageSize);
        return total > 0 ? total : 1;
    }

    get paginatedInvoices() {
        const start = (this.currentPage - 1) * this.pageSize;
        return this.filteredInvoices.slice(start, start + this.pageSize);
    }

    get startItem() {
        if (this.filteredCount === 0) return 0;
        return (this.currentPage - 1) * this.pageSize + 1;
    }

    get endItem() {
        if (this.filteredCount === 0) return 0;
        return Math.min(this.currentPage * this.pageSize, this.filteredCount);
    }

    get isPrevDisabled() {
        return this.currentPage <= 1;
    }

    get isNextDisabled() {
        return this.currentPage >= this.totalPages;
    }

    get hasMultiplePages() {
        return this.totalPages > 1;
    }

    /* ═══════════════════════════════════════════
       UTILS
    ═══════════════════════════════════════════ */
    formatCurrency(value) {
        if (value == null || value === '') return '—';
        return new Intl.NumberFormat('fr-MA', {
            style              : 'decimal',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(value) + ' MAD';
    }

    formatDate(dateStr) {
        if (!dateStr) return '—';
        const d = new Date(dateStr);
        return d.toLocaleDateString('fr-FR', { day: '2-digit', month: 'short', year: 'numeric' });
    }

    getBadgeClass(status) {
        const map = {
            'En cours de création'   : 'badge badge-pending',
            'En cours de validation' : 'badge badge-validation',
            'Validée'                : 'badge badge-paid',
            'Scannée'                : 'badge badge-scanned',
            'Rejetée'                : 'badge badge-rejected',
            'Annulée'                : 'badge badge-cancelled',
        };
        return map[status] || 'badge badge-default';
    }

    getDotStyle(status) {
        const colors = {
            'En cours de création'   : '#F5A623',
            'En cours de validation' : '#2E6DA4',
            'Validée'                : '#3A9E10',
            'Scannée'                : '#0B5D3B',
            'Rejetée'                : '#D94040',
            'Annulée'                : '#9E9E9E',
        };
        const color = colors[status] || '#6B8070';
        return `background:${color}`;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}