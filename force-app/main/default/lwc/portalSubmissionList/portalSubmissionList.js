/* import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getMySubmissions from '@salesforce/apex/SupplierPortalController.getMySubmissions';

export default class PortalSubmissionList extends NavigationMixin(LightningElement) {
    @track searchKey = '';
    submissions;
    error;

    // Utilisation du searchKey dynamique pour l'Apex
    @wire(getMySubmissions, { searchKey: '$searchKey' })
    wiredSubmissions({ error, data }) {
        if (data) {
            this.submissions = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.submissions = undefined;
            console.error('Error fetching submissions:', error);
        }
    }

    get hasSubmissions() {
        return this.submissions && this.submissions.length > 0;
    }

    handleSearchChange(event) {
        const searchValue = event.target.value;
        // Debounce de 300ms pour optimiser les appels serveurs
        clearTimeout(this.searchTimeout);
        this.searchTimeout = setTimeout(() => {
            this.searchKey = searchValue;
        }, 300);
    }

    handleViewDetails(event) {
        const submissionId = event.target.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: {
                name: 'Soumission_Detail_1__c'
            },
            state: {
                recordId: submissionId
            }
        });
    }
}*/

import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getMySubmissions from '@salesforce/apex/SupplierPortalController.getMySubmissions';

export default class PortalSubmissionList extends NavigationMixin(LightningElement) {
    @track searchKey = '';
    @track showBanner = true;
    @track currentSentPage = 1;
    sentPageSize = 10;
    submissions;
    error;

    // ── Wire ────────────────────────────────────────────────────
    @wire(getMySubmissions, { searchKey: '$searchKey' })
    wiredSubmissions({ error, data }) {
        if (data) {
            this.submissions = data;
            this.error = undefined;
            this.currentSentPage = 1;
        } else if (error) {
            this.error = error;
            this.submissions = undefined;
            console.error('Error fetching submissions:', error);
        }
    }

    // ── Helpers date ──────────────────────────────────────────────
    _daysUntil(dateStr) {
        if (!dateStr) return null;
        const diff = new Date(dateStr) - Date.now();
        return Math.ceil(diff / 86400000);
    }

    _isUrgent(dateStr) {
        const d = this._daysUntil(dateStr);
        return d !== null && d >= 0 && d <= 3;
    }

    _isClosed(dateStr) {
        const d = this._daysUntil(dateStr);
        return d !== null && d < 0;
    }

    _dayCounterLabel(dateStr) {
        const d = this._daysUntil(dateStr);
        if (d === null) return '';
        if (d < 0)   return 'Clôturé';
        if (d === 0) return "Clôture aujourd'hui";
        if (d === 1) return 'Clôture demain';
        return `Clôturé dans ${d} jour${d > 1 ? 's' : ''}`;
    }

    _dayCounterClass(dateStr) {
        const d = this._daysUntil(dateStr);
        if (d === null) return '';
        if (d < 0)  return 'day-counter day-closed';
        if (d <= 3) return 'day-counter day-urgent';
        if (d <= 7) return 'day-counter day-warning';
        return 'day-counter day-ok';
    }

    // ── Drafts (Brouillon) ─────────────────────────────────────────
    get draftSubmissions() {
        if (!this.submissions) return [];
        return this.submissions
            .filter(s => s.Statut__c === 'Brouillon')
            .map(s => {
                const dateStr = s.Appel_Offres__r?.Date_Limite_Reponse__c;
                const urgent  = this._isUrgent(dateStr);
                const closed  = this._isClosed(dateStr);
                return {
                    ...s,
                    isUrgent        : urgent,
                    isClosed        : closed,
                    dayCounterLabel : this._dayCounterLabel(dateStr),
                    dayCounterClass : this._dayCounterClass(dateStr),
                    rowClass        : urgent
                        ? 'sub-row is-draft is-urgent'
                        : closed
                            ? 'sub-row is-draft is-closed'
                            : 'sub-row is-draft'
                };
            });
    }

    get openDraftSubmissions() {
        return this.draftSubmissions.filter(s => !s.isClosed);
    }

    get closedDraftSubmissions() {
        return this.draftSubmissions
            .filter(s => s.isClosed)
            .map(s => ({
                ...s,
                rowClass: 'sub-row is-draft is-closed'
            }));
    }

    // ── Sent submissions ───────────────────────────────────────────
    get sentSubmissions() {
        if (!this.submissions) return [];
        return this.submissions
            .filter(s => s.Statut__c !== 'Brouillon')
            .map(s => ({
                ...s,
                badgeClass : this._badgeClass(s.Statut__c),
                badgeLabel : this._badgeLabel(s.Statut__c),
                rowClass   : 'sub-row'
            }));
    }

    get totalSentPages() {
        return Math.max(1, Math.ceil(this.sentCount / this.sentPageSize));
    }

    get paginatedSentSubmissions() {
        const start = (this.currentSentPage - 1) * this.sentPageSize;
        return this.sentSubmissions.slice(start, start + this.sentPageSize);
    }

    get sentStartItem() {
        if (!this.sentCount) return 0;
        return (this.currentSentPage - 1) * this.sentPageSize + 1;
    }

    get sentEndItem() {
        if (!this.sentCount) return 0;
        return Math.min(this.currentSentPage * this.sentPageSize, this.sentCount);
    }

    get isSentPrevDisabled() {
        return this.currentSentPage <= 1;
    }

    get isSentNextDisabled() {
        return this.currentSentPage >= this.totalSentPages;
    }

    // ── Banner (most urgent draft) ─────────────────────────────────
    get urgentDraft() {
        const urgents = this.openDraftSubmissions.filter(s => s.isUrgent);
        if (!urgents.length) return null;
        return urgents.sort((a, b) => {
            const da = new Date(a.Appel_Offres__r?.Date_Limite_Reponse__c);
            const db = new Date(b.Appel_Offres__r?.Date_Limite_Reponse__c);
            return da - db;
        })[0];
    }

    get showUrgentBanner() {
        return this.showBanner && !!this.urgentDraft;
    }

    get bannerDaysUntil() {
        if (!this.urgentDraft) return null;
        return this._daysUntil(this.urgentDraft.Appel_Offres__r?.Date_Limite_Reponse__c);
    }

    get bannerDaysLabel() {
        const d = this.bannerDaysUntil;
        if (d === null) return '';
        if (d === 0) return "arrive à échéance aujourd'hui";
        if (d === 1) return 'arrive à échéance dans 1 jour';
        return `arrive à échéance dans ${d} jours`;
    }

    get bannerAOName() {
        return this.urgentDraft?.Appel_Offres__r?.Name || '';
    }

    get bannerCategory() {
        return this.urgentDraft?.Appel_Offres__r?.Category__c || '';
    }

    get bannerDeadline() {
        const dateStr = this.urgentDraft?.Appel_Offres__r?.Date_Limite_Reponse__c;
        if (!dateStr) return '';
        return new Date(dateStr).toLocaleDateString('fr-FR', {
            day: '2-digit', month: 'long', year: 'numeric'
        });
    }

    get bannerUrgentId() {
        return this.urgentDraft?.Id;
    }

    // ── Booleans ──────────────────────────────────────────────────
    get hasSubmissions() { return this.submissions && this.submissions.length > 0; }
    get hasDrafts()      { return this.openDraftSubmissions.length > 0; }
    get hasClosedDrafts(){ return this.closedDraftSubmissions.length > 0; }
    get hasSent()        { return this.sentSubmissions.length > 0; }

    // ── Counts ────────────────────────────────────────────────────
    get totalCount()      { return this.submissions ? this.submissions.length : 0; }
    get draftCount()      { return this.openDraftSubmissions.length; }
    get closedDraftCount(){ return this.closedDraftSubmissions.length; }
    get sentCount()       { return this.sentSubmissions.length; }
    get submittedCount()  { return this._countByStatus('Soumis'); }
    get retainedCount()   { return this._countByStatus('Retenu'); }
    get rejectedCount()   { return this._countByStatus('Non Retenu'); }

    _countByStatus(status) {
        if (!this.submissions) return 0;
        return this.submissions.filter(s => s.Statut__c === status).length;
    }

    // ── Badge helpers ──────────────────────────────────────────────
    _badgeClass(status) {
        const map = {
            'Soumis'        : 'badge b-soumise',
            'Disqualifié'   : 'badge b-disq',
            'Retenu'        : 'badge b-ret',
            'Non Retenu'    : 'badge b-nonret',
            'En évaluation' : 'badge b-eval',
        };
        return map[status] || 'badge b-soumise';
    }

    _badgeLabel(status) {
        const map = {
            'Soumis'        : 'Soumise',
            'Disqualifié'   : 'Disqualifié',
            'Retenu'        : '✓ Retenue',
            'Non Retenu'    : 'Non retenu',
            'En évaluation' : 'En évaluation',
        };
        return map[status] || status;
    }

    // ── Handlers ──────────────────────────────────────────────────
    /*handleSearchChange(event) {
        clearTimeout(this.searchTimeout);
        this.searchTimeout = setTimeout(() => {
            this.searchKey = event.target.value;
        }, 300);
    }*/ 

   handleSearchChange(event) {
    const searchValue = event.target.value;
    clearTimeout(this.searchTimeout);

    this.searchTimeout = setTimeout(() => {
        this.searchKey = searchValue;
        this.currentSentPage = 1;
    }, 300);
    }

    handlePrevSentPage() {
        if (!this.isSentPrevDisabled) {
            this.currentSentPage -= 1;
        }
    }

    handleNextSentPage() {
        if (!this.isSentNextDisabled) {
            this.currentSentPage += 1;
        }
    }


    handleCloseBanner() {
        this.showBanner = false;
    }

    handleContinueDraft(event) {
        const submissionId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: { name: 'Ma_soumission__c' },
            state: { recordId: submissionId }
        });
    }

    handleViewDetails(event) {
        const submissionId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: { name: 'Soumission_Detail_1__c' },
            state: { recordId: submissionId }
        });
    }
}