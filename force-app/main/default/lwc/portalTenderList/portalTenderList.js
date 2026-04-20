import { LightningElement, wire, track, api } from 'lwc';
import getTenders from '@salesforce/apex/SupplierPortalController.getTenders';
import getOrCreateSubmission from '@salesforce/apex/SupplierPortalController.getOrCreateSubmission';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import isGuest from '@salesforce/user/isGuest';
import LightningAlert from 'lightning/alert';

export default class PortalTenderList extends NavigationMixin(LightningElement) {
    @api tenderMode = 'Public';
    @track searchKey = '';
    @track filterType = 'all';
    @track categoryFilter = 'all';
    @track dateFilter = 'closest';
    @track showFilterMenu = false;
    @track showCategoryMenu = false;
    @track showDateMenu = false;
    @track currentPage = 1;
    pageSize = 6;
    allTenders = [];
    error;

    connectedCallback() {
        this._syncTenderModeFromUrl();
    }

    _syncTenderModeFromUrl() {
        const pathname = typeof window !== 'undefined' && window.location ? window.location.pathname : '';
        const lowerPath = pathname.toLowerCase();

        if (lowerPath.includes('/restreint')) {
            this.tenderMode = 'Restricted';
        } else if (lowerPath.includes('/ouvert')) {
            this.tenderMode = 'Public';
        }
    }

    /* ── COMPUTED DATA ── */
    get filteredTenders() {
        if (!this.allTenders) return [];

        const now = new Date();
        const todayStr = now.toDateString();

        let processed = this.allTenders.map(ao => {
            const deadline = ao.tenderRecord.Date_Limite_Reponse__c
                ? new Date(ao.tenderRecord.Date_Limite_Reponse__c)
                : null;
            const pubDate = ao.tenderRecord.Date_Publication__c
                ? new Date(ao.tenderRecord.Date_Publication__c)
                : null;

            const diffMs   = deadline ? deadline - now : null;
            const diffDays  = diffMs !== null ? diffMs / (1000 * 60 * 60 * 24) : null;
            const diffHours = diffMs !== null ? diffMs / (1000 * 60 * 60) : null;

            const isClosed  = diffMs !== null && diffMs <= 0;
            const isUrgent  = !isClosed && diffHours !== null && diffHours <= 48;
            const isSoon    = !isClosed && !isUrgent && diffDays !== null && diffDays <= 3;
            const isNew     = pubDate ? pubDate.toDateString() === todayStr : false;

            // Dynamic classes
            let cardClass = isClosed ? 'ao-card-closed' : 'ao-card';

            let deadlineBoxClass = 'ao-deadline';
            let countdownClass   = 'deadline-countdown';
            if (isUrgent) {
                deadlineBoxClass = 'ao-deadline-urgent';
                countdownClass   = 'deadline-countdown-urgent';
            } else if (isSoon) {
                deadlineBoxClass = 'ao-deadline-soon';
                countdownClass   = 'deadline-countdown-soon';
            }

            return {
                ...ao,
                isClosed,
                isUrgent,
                isSoon,
                isNew,
                cardClass,
                deadlineBoxClass,
                countdownClass,
                deadlineCountdown: this.formatCountdown(diffMs, isClosed),
                categoryEmoji: this.getCategoryEmoji(ao.tenderRecord.Category__c)
            };
        });

        // Category filter
        if (this.categoryFilter !== 'all') {
            processed = processed.filter(ao => ao.tenderRecord.Category__c === this.categoryFilter);
        }

        // Sort
        processed.sort((a, b) => {
            const da = a.tenderRecord.Date_Limite_Reponse__c ? new Date(a.tenderRecord.Date_Limite_Reponse__c) : new Date(0);
            const db = b.tenderRecord.Date_Limite_Reponse__c ? new Date(b.tenderRecord.Date_Limite_Reponse__c) : new Date(0);
            return this.dateFilter === 'farthest' ? db - da : da - db;
        });

        return processed;
    }

    get paginatedTenders() {
        const all = this.filteredTenders;
        if (!all.length) return [];
        const start = (this.currentPage - 1) * this.pageSize;
        return all.slice(start, start + this.pageSize);
    }

    get filterLabel() {
        const labels = { all: 'Statut', not_submitted: 'À soumissionner', submitted: 'Déjà soumis' };
        return labels[this.filterType] || 'Statut';
    }

    get categoryLabel() {
        const labels = {
            all: 'Catégorie',
            'Produits de marché': 'Produits de marché',
            'Systèmes d\'informations': 'SI',
            'Service et ouvrage': 'Service & ouvrage'
        };
        return labels[this.categoryFilter] || 'Catégorie';
    }

    get dateLabel() {
        return this.dateFilter === 'farthest' ? 'Date (éloignée)' : 'Date limite';
    }

    get tendersCount() { return this.filteredTenders.length; }
    get isEmpty()      { return this.filteredTenders.length === 0; }

    get totalPages() {
        return Math.max(1, Math.ceil(this.tendersCount / this.pageSize));
    }

    get startItem() {
        if (!this.tendersCount) return 0;
        return (this.currentPage - 1) * this.pageSize + 1;
    }

    get endItem() {
        if (!this.tendersCount) return 0;
        return Math.min(this.currentPage * this.pageSize, this.tendersCount);
    }

    get hasPagination() {
        return this.tendersCount > 0;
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

    get pageItems() {
        const total = this.totalPages;
        const current = this.currentPage;
        const items = [];

        if (total <= 7) {
            for (let i = 1; i <= total; i++) {
                items.push({
                    key: `p-${i}`,
                    page: i,
                    label: String(i),
                    isCurrent: i === current,
                    isEllipsis: false,
                    className: i === current ? 'pagination-page is-current' : 'pagination-page'
                });
            }
            return items;
        }

        items.push({
            key: 'p-1',
            page: 1,
            label: '1',
            isCurrent: current === 1,
            isEllipsis: false,
            className: current === 1 ? 'pagination-page is-current' : 'pagination-page'
        });

        if (current > 3) {
            items.push({ key: 'e-left', page: null, label: '...', isCurrent: false, isEllipsis: true });
        }

        const start = Math.max(2, current - 1);
        const end = Math.min(total - 1, current + 1);
        for (let i = start; i <= end; i++) {
            items.push({
                key: `p-${i}`,
                page: i,
                label: String(i),
                isCurrent: i === current,
                isEllipsis: false,
                className: i === current ? 'pagination-page is-current' : 'pagination-page'
            });
        }

        if (current < total - 2) {
            items.push({ key: 'e-right', page: null, label: '...', isCurrent: false, isEllipsis: true });
        }

        items.push({
            key: `p-${total}`,
            page: total,
            label: String(total),
            isCurrent: current === total,
            isEllipsis: false,
            className: current === total ? 'pagination-page is-current' : 'pagination-page'
        });
        return items;
    }

    get pageSummary() {
        if (!this.tendersCount) return '0 resultat';
        const start = (this.currentPage - 1) * this.pageSize + 1;
        const end = Math.min(this.currentPage * this.pageSize, this.tendersCount);
        return `${start}-${end} sur ${this.tendersCount}`;
    }

    /* ── WIRE ── */
    @wire(getTenders, { searchKey: '$searchKey', filterType: '$filterType', tenderMode: '$tenderMode' })
    wiredTenders({ error, data }) {
        if (data) {
            this.allTenders = data;
            this.error = undefined;
            this.currentPage = 1;
        } else if (error) {
            this.error = error;
            this.allTenders = undefined;
        }
    }

    /* ── HELPERS ── */
    getCategoryEmoji(category) {
        const cats = {
            'Produits de marché'     : '📦',
            'Systèmes d\'informations': '🖥️',
            'Service et ouvrage'     : '🏗️'
        };
        return cats[category] || '📂';
    }

    formatCountdown(diffMs, isClosed) {
        if (isClosed || diffMs === null) return '🔒 Clôturé';
        const diffDays  = Math.floor(diffMs / (1000 * 60 * 60 * 24));
        const diffHours = Math.floor((diffMs % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60));
        if (diffDays > 0) return `⏳ ${diffDays}j ${diffHours}h restants`;
        if (diffHours > 0) return `⏳ ${diffHours}h restantes`;
        const diffMin = Math.floor((diffMs % (1000 * 60 * 60)) / (1000 * 60));
        return `⏳ ${diffMin}min restantes`;
    }

    /* ── HANDLERS ── */
    handleSearch(event) {
        clearTimeout(this.searchTimeout);
        const v = event.target.value;
        this.searchTimeout = setTimeout(() => {
            this.searchKey = v;
            this.currentPage = 1;
        }, 300);
    }

    toggleFilterMenu()   { this.showFilterMenu   = !this.showFilterMenu;   this.showCategoryMenu = false; this.showDateMenu = false; }
    toggleCategoryMenu() { this.showCategoryMenu = !this.showCategoryMenu; this.showFilterMenu   = false; this.showDateMenu = false; }
    toggleDateMenu()     { this.showDateMenu     = !this.showDateMenu;     this.showFilterMenu   = false; this.showCategoryMenu = false; }

    handleFilterChange(event) {
        this.filterType = event.target.dataset.filter;
        this.showFilterMenu = false;
        this.currentPage = 1;
    }

    handleCategoryChange(event) {
        this.categoryFilter = event.target.dataset.filter;
        this.showCategoryMenu = false;
        this.currentPage = 1;
    }

    handleDateChange(event) {
        this.dateFilter = event.target.dataset.filter;
        this.showDateMenu = false;
        this.currentPage = 1;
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

    handlePageClick(event) {
        const nextPage = Number(event.currentTarget.dataset.page);
        if (!Number.isNaN(nextPage) && nextPage >= 1 && nextPage <= this.totalPages) {
            this.currentPage = nextPage;
        }
    }

    handleNavigateToAO(event) {
        const recordId = event.target.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName: 'Appel_Offres__c', actionName: 'view' }
        });
    }

    handleGoToSubmission(event) {
        const subId = event.target.dataset.subid;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: { name: 'Soumission_Detail_1__c' },
            state: { recordId: subId }
        });
    }

    handleSoumissionner(event) {
        if (isGuest) {
            LightningAlert.open({
                message: 'Vous devez être connecté pour soumissionner.',
                theme: 'info',
                label: 'Connexion requise'
            }).then(() => {
                this[NavigationMixin.Navigate]({ type: 'comm__namedPage', attributes: { name: 'Login' } });
            });
            return;
        }
        const aoId = event.target.dataset.id;
        getOrCreateSubmission({ aoId })
            .then(submissionId => {
                this[NavigationMixin.Navigate]({
                    type: 'comm__namedPage',
                    attributes: { name: 'Ma_soumission__c' },
                    state: { recordId: submissionId }
                });
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Erreur',
                    message: error.body ? error.body.message : error.message,
                    variant: 'error'
                }));
            });
    }
}