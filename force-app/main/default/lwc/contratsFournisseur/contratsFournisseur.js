import { LightningElement, api, track } from 'lwc';
import { NavigationMixin }                   from 'lightning/navigation';
import { ShowToastEvent }                    from 'lightning/platformShowToastEvent';
import isGuest from '@salesforce/user/isGuest';
import getKpis      from '@salesforce/apex/ContratsFournisseurController.getKpis';
import getContrats  from '@salesforce/apex/ContratsFournisseurController.getContrats';
import getContratDetail from '@salesforce/apex/ContratsFournisseurController.getContratDetail';
import getCurrentUserFournisseurId from '@salesforce/apex/ContratsFournisseurController.getCurrentUserFournisseurId';

// Délai de debounce pour la recherche (ms)
const DEBOUNCE_DELAY = 300;

export default class ContratsFournisseur extends NavigationMixin(LightningElement) {

    // ─── Props entrantes ──────────────────────────────────────────────────────
    @api fournisseurId;          // Id du fournisseur (passé via la page Experience)

    // ─── State ────────────────────────────────────────────────────────────────
    @track contrats        = [];
    @track filteredContrats = [];
    @track kpis            = null;
    @track selectedContrat = null;
    @track isLoading       = false;
    @track hasError        = false;
    @track errorMessage    = '';
    @track isPanelOpen     = false;

    searchTerm     = '';
    activeFilter   = 'all';
    sortAscending  = true;
    currentPage    = 1;
    pageSize       = 6;
    pageSizeOptions = [6, 12, 24];
    _searchTimeout = null;

    getErrorMessage(error, fallbackMessage) {
        return error?.body?.message || error?.message || fallbackMessage;
    }

    isSalesforceId(value) {
        return typeof value === 'string' && /^[a-zA-Z0-9]{15}([a-zA-Z0-9]{3})?$/.test(value);
    }

    // ─── Lifecycle ────────────────────────────────────────────────────────────
    async connectedCallback() {
        if (isGuest && !this.isSalesforceId(this.fournisseurId)) {
            this.hasError = true;
            this.errorMessage = 'Utilisateur invité détecté: renseignez un ID Fournisseur valide dans les propriétés du composant ou connectez-vous.';
            return;
        }

        // Si fournisseurId est absent ou invalide, le récupérer automatiquement
        if (!this.isSalesforceId(this.fournisseurId)) {
            try {
                this.fournisseurId = await getCurrentUserFournisseurId();
                
                if (!this.isSalesforceId(this.fournisseurId)) {
                    this.hasError = true;
                    this.errorMessage = 'Impossible de récupérer l\'ID Fournisseur de l\'utilisateur connecté.';
                    return;
                }
            } catch (error) {
                this.hasError = true;
                this.errorMessage = this.getErrorMessage(error, 'Erreur lors de la récupération du Fournisseur.');
                return;
            }
        }

        this.loadData();
    }

    disconnectedCallback() {
        clearTimeout(this._searchTimeout);
    }

    // ─── Data Loading ─────────────────────────────────────────────────────────
    async loadData() {
        this.isLoading = true;
        this.hasError  = false;
        
        try {
            const [kpiData, contratsData] = await Promise.all([
                getKpis({ fournisseurId: this.fournisseurId }),
                getContrats({
                    fournisseurId: this.fournisseurId,
                    statusFilter: 'all',
                    searchTerm: ''
                })
            ]);

            this.kpis     = kpiData;
            this.contrats = this.enrichContrats(contratsData);
            
            this.applyFilters();
        } catch (error) {
            this.hasError     = true;
            this.errorMessage = this.getErrorMessage(error, 'Erreur lors du chargement des contrats.');
        } finally {
            this.isLoading = false;
        }
    }

    // ─── Enrichissement des wrappers (classes CSS, labels) ────────────────────
    enrichContrats(rawList) {
        if (!rawList) return [];
        return rawList.map(c => this.buildCardProps(c));
    }

    buildCardProps(c) {
        const status = c.computedStatus; // active | soon | expired | pending

        const badgeMap = {
            active : { label: 'Actif',               cssClass: 'badge green'  },
            soon   : { label: 'Expire bientôt',      cssClass: 'badge amber'  },
            expired: { label: 'Expiré',              cssClass: 'badge red'    },
            pending: { label: 'En attente signature',cssClass: 'badge blue'   }
        };
        const accentMap = {
            active : 'card-accent green-accent',
            soon   : 'card-accent amber-accent',
            expired: 'card-accent red-accent',
            pending: 'card-accent blue-accent'
        };
        const progressMap = {
            active : 'progress-fill green-fill',
            soon   : 'progress-fill amber-fill',
            expired: 'progress-fill red-fill',
            pending: 'progress-fill blue-fill'
        };

        return {
            ...c,
            badgeLabel        : badgeMap[status]?.label      || status,
            badgeClass        : badgeMap[status]?.cssClass    || 'badge',
            accentClass       : accentMap[status]             || 'card-accent',
            cardClass         : 'contract-card',
            progressFillClass : progressMap[status]           || 'progress-fill green-fill',
            progressStyle     : `width:${c.consumedPercent || 0}%`,
            progressStyleObject: { width: `${c.consumedPercent || 0}%` },
            isSoon            : status === 'soon',
            isPending         : status === 'pending',
            isExpiredOrSoon   : status === 'expired' || status === 'soon'
        };
    }

    // ─── Filtres & Recherche ──────────────────────────────────────────────────
    applyFilters() {
        let list = [...this.contrats];

        // Filtre statut
        if (this.activeFilter !== 'all') {
            list = list.filter(c => c.computedStatus === this.activeFilter);
        }

        // Recherche textuelle
        if (this.searchTerm.trim()) {
            const q = this.searchTerm.toLowerCase();
            list = list.filter(c =>
                (c.name  && c.name.toLowerCase().includes(q)) ||
                (c.title && c.title.toLowerCase().includes(q))
            );
        }

        // Tri par date fin
        list.sort((a, b) => {
            const da = a.dateFin ? new Date(a.dateFin) : new Date(0);
            const db = b.dateFin ? new Date(b.dateFin) : new Date(0);
            return this.sortAscending ? da - db : db - da;
        });

        this.filteredContrats = list;
        this.currentPage = 1;
    }

    // ─── Handlers : filtres ───────────────────────────────────────────────────
    handleFilterAll()     { this.setFilter('all');     }
    handleFilterActive()  { this.setFilter('active');  }
    handleFilterSoon()    { this.setFilter('soon');    }
    handleFilterExpired() { this.setFilter('expired'); }
    handleFilterPending() { this.setFilter('pending'); }

    setFilter(filter) {
        this.activeFilter = filter;
        this.applyFilters();
    }

    handleClearFilters() {
        this.searchTerm = '';
        this.activeFilter = 'all';
        this.sortAscending = true;
        this.currentPage = 1;
        this.applyFilters();
    }

    handleSearch(event) {
        this.searchTerm = event.target.value;
        clearTimeout(this._searchTimeout);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._searchTimeout = setTimeout(() => {
            this.applyFilters();
        }, DEBOUNCE_DELAY);
    }

    toggleSort() {
        this.sortAscending = !this.sortAscending;
        this.applyFilters();
    }

    handlePageSizeChange(event) {
        const size = parseInt(event.target.value, 10);
        if (this.pageSizeOptions.includes(size)) {
            this.pageSize = size;
            this.currentPage = 1;
        }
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

    // ─── Handlers : detail panel ──────────────────────────────────────────────
    async handleCardClick(event) {
        const id = event.currentTarget.dataset.id;
        await this.openDetail(id);
    }

    async handleViewDetail(event) {
        event.stopPropagation();
        const id = event.currentTarget.dataset.id;
        await this.openDetail(id);
    }

    async openDetail(id) {
        try {
            this.isPanelOpen = true;
            const detail =  await getContratDetail({ contratId: id });

            // Apex responses are read-only proxies; clone before enriching.
            const lignes = Array.isArray(detail?.lignes)
                ? detail.lignes.map(ligne => ({
                    ...ligne,
                    ligneStatusClass: ligne.statut === 'Actif' ? 'ligne-badge green' : 'ligne-badge'
                }))
                : [];

            const selected = detail
                ? {
                    ...detail,
                    lignes,
                    consumedPercent: detail.consumedPercent ?? 0
                }
                : null;

            this.selectedContrat = selected;
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur',
                message: this.getErrorMessage(error, 'Impossible de charger le détail.'),
                variant: 'error'
            }));
        }
    }

    closeDetail() {
        this.isPanelOpen   = false;
        this.selectedContrat = null;
    }

    // ─── Computed properties ──────────────────────────────────────────────────
    get visibleCount() {
        return this.filteredContrats.length;
    }

    get filteredCount() {
        return this.filteredContrats.length;
    }

    get paginatedContrats() {
        const start = (this.currentPage - 1) * this.pageSize;
        return this.filteredContrats.slice(start, start + this.pageSize);
    }

    get totalPages() {
        return Math.max(1, Math.ceil(this.filteredContrats.length / this.pageSize));
    }

    get startItem() {
        if (!this.filteredContrats.length) return 0;
        return (this.currentPage - 1) * this.pageSize + 1;
    }

    get endItem() {
        if (!this.filteredContrats.length) return 0;
        return Math.min(this.currentPage * this.pageSize, this.filteredContrats.length);
    }

    get isPrevDisabled() {
        return this.currentPage <= 1;
    }

    get isNextDisabled() {
        return this.currentPage >= this.totalPages;
    }

    get hasContrats() {
        return this.filteredContrats.length > 0;
    }

    get hasExpiringContracts() {
        return this.kpis && this.kpis.expirentBientot > 0;
    }

    get hasLignes() {
        return this.selectedContrat?.lignes?.length > 0;
    }

    get overlayClass() {
        return this.isPanelOpen ? 'overlay open' : 'overlay';
    }

    get detailPanelClass() {
        return this.isPanelOpen ? 'detail-panel open' : 'detail-panel';
    }

    get sortLabel() {
        return this.sortAscending ? 'Date ↑' : 'Date ↓';
    }

    get pageSizeValue() {
        return String(this.pageSize);
    }

    get pageSizePicklistOptions() {
        return this.pageSizeOptions.map(size => ({
            label: `${size} / page`,
            value: String(size)
        }));
    }

    get showPaginationBar() {
        return this.filteredContrats.length > 0;
    }

    get selectedContratBadgeClass() {
        if (!this.selectedContrat) return 'badge';
        const map = {
            active : 'badge green',
            soon   : 'badge amber',
            expired: 'badge red',
            pending: 'badge blue'
        };
        return map[this.selectedContrat.computedStatus] || 'badge';
    }

    get selectedContratBadgeLabel() {
        if (!this.selectedContrat) return '';
        const map = {
            active : 'Actif',
            soon   : 'Expire bientôt',
            expired: 'Expiré',
            pending: 'En attente signature'
        };
        return map[this.selectedContrat.computedStatus] || '';
    }

    get selectedContratProgressStyle() {
        const pct = this.selectedContrat?.consumedPercent || 0;
        return `width:${pct}%`;
    }

    get selectedContratAlertVisible() {
        return this.selectedContrat?.computedStatus === 'soon' &&
               this.selectedContrat?.nbrJoursExpiration != null;
    }

    // Classe CSS pour chaque onglet de filtre
    filterTabClass(filter) {
        return this.activeFilter === filter ? 'filter-btn active' : 'filter-btn';
    }

    // Classe statut des lignes
    getLigneStatusClass(ligne) {
        return ligne.statut === 'Actif' ? 'ligne-badge green' : 'ligne-badge';
    }

    // Filter tab button classes (getters to avoid method calls in template)
    get allFilterClass() { return this.filterTabClass('all'); }
    get activeFilterClass() { return this.filterTabClass('active'); }
    get soonFilterClass() { return this.filterTabClass('soon'); }
    get expiredFilterClass() { return this.filterTabClass('expired'); }
    get pendingFilterClass() { return this.filterTabClass('pending'); }

}