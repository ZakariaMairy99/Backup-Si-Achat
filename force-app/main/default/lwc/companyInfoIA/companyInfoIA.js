import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import searchCompanyData from '@salesforce/apex/CompanyInfoSearchService.searchCompanyData';
import saveScore from '@salesforce/apex/CompanyInfoSearchService.saveScore';
import getExistingData from '@salesforce/apex/CompanyInfoSearchService.getExistingData';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const ACCOUNT_FIELDS = ['Account.Name'];

export default class CompanyInfoIA extends LightningElement {
    @api recordId;
    
    @track isLoading = false;
    @track companyData = null;
    @track companyName = '';
    @track score = 0;
    @track fromCache = false;
    @track lastSearchDate = '';
    @track resumeCopied = false;

    @wire(getRecord, { recordId: '$recordId', fields: ACCOUNT_FIELDS })
    account;

    @wire(getExistingData, { accountId: '$recordId' })
    wiredExistingData({ error, data }) {
        if (data) {
            this.companyData = data;
            this.fromCache = true;
            this.score = data.AI_Score__c
                ? parseInt(data.AI_Score__c, 10)
                : this.computeScore(data);
            if (data.AI_LastSearchDate__c) {
                this.lastSearchDate = new Date(data.AI_LastSearchDate__c).toLocaleDateString('fr-FR');
            }
            this.isLoading = false;
        } else if (error) {
            this.isLoading = false;
        } else if (data === null) {
            this.triggerFirstSearch();
        }
    }

    get hasData() {
        return this.companyData != null && !this.isLoading;
    }

    get companyInitials() {
        if (this.account && this.account.data) {
            const name = this.account.data.fields.Name.value;
            return name ? name.substring(0, 2).toUpperCase() : '';
        }
        return '';
    }

    get currentDate() {
        const monthNames = [
            'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
            'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'
        ];
        const today = new Date();
        const month = monthNames[today.getMonth()];
        const year = today.getFullYear();
        return `${month} ${year}`;
    }

    get scoreLabel() {
        if (this.score >= 8) {
            return { text: 'Recommandé', cssClass: 'verdict-green' };
        } else if (this.score >= 5) {
            return { text: 'Acceptable', cssClass: 'verdict-orange' };
        } else if (this.score >= 3) {
            return { text: 'Données limitées', cssClass: 'verdict-yellow' };
        } else {
            return { text: 'Insuffisant', cssClass: 'verdict-red' };
        }
    }

    get scoreDescription() {
        if (this.score >= 8) {
            return 'Entreprise solide';
        } else if (this.score >= 5) {
            return 'Entreprise acceptable';
        } else if (this.score >= 3) {
            return 'Données limitées';
        } else {
            return 'Informations insuffisantes';
        }
    }

    get verdictBadgeClass() {
        return `verdict-badge ${this.scoreLabel.cssClass}`;
    }

    get dataQualityValue() {
        if (this.companyData && this.companyData.DataQuality) {
            return this.companyData.DataQuality;
        }
        return 'low';
    }

    get dataQualityLabel() {
        if (this.dataQualityValue === 'high') {
            return 'Données fiables';
        }
        if (this.dataQualityValue === 'medium') {
            return 'Données partielles';
        }
        return 'Données insuffisantes';
    }

    get dataQualityBadgeClass() {
        return `quality-pill quality-${this.dataQualityValue}`;
    }

    get capitalClass() {
        return this.companyData && this.companyData.Capital !== 'Non renseigné'
            ? 'metric-val' : 'metric-val metric-empty';
    }

    get employesClass() {
        return this.companyData && this.companyData.Employes !== 'Non renseigné'
            ? 'metric-val' : 'metric-val metric-empty';
    }

    get siegeClass() {
        return this.companyData && this.companyData.Siege !== 'Non renseigné'
            ? 'metric-val' : 'metric-val metric-empty';
    }

    get dateCreationClass() {
        return this.companyData && this.companyData.DateCreation !== 'Non renseigné'
            ? 'metric-val' : 'metric-val metric-empty';
    }

    get capitalDisplay() {
        return this.companyData && this.companyData.Capital !== 'Non renseigné'
            ? this.companyData.Capital : '—';
    }

    get employesDisplay() {
        return this.companyData && this.companyData.Employes !== 'Non renseigné'
            ? this.companyData.Employes : '—';
    }

    get siegeDisplay() {
        return this.companyData && this.companyData.Siege !== 'Non renseigné'
            ? this.companyData.Siege : '—';
    }

    get dateCreationDisplay() {
        return this.companyData && this.companyData.DateCreation !== 'Non renseigné'
            ? this.companyData.DateCreation : '—';
    }

    get wikipediaUrl() {
        if (this.account && this.account.data) {
            const name = this.account.data.fields.Name.value;
            return `https://fr.wikipedia.org/wiki/${encodeURIComponent(name)}`;
        }
        return 'https://fr.wikipedia.org';
    }

    get lastUpdatedLabel() {
        if (!this.lastSearchDate) {
            return '';
        }
        const parts = this.lastSearchDate.split('/');
        if (parts.length !== 3) {
            return '';
        }
        const saved = new Date(parts[2], parts[1] - 1, parts[0]);
        const today = new Date();
        const diffMs = today - saved;
        const diffDays = Math.floor(diffMs / (1000 * 60 * 60 * 24));
        if (diffDays === 0) {
            return 'Mis à jour aujourd\'hui';
        }
        if (diffDays === 1) {
            return 'Mis à jour il y a 1 jour';
        }
        return `Mis à jour il y a ${diffDays} jours`;
    }

    get showLastUpdated() {
        return this.lastSearchDate && this.lastSearchDate !== '';
    }

    get copyButtonLabel() {
        return this.resumeCopied ? '✅ Copié !' : '📋 Copier le résumé';
    }

    isMissingValue(value) {
        return value === 'Non renseigné';
    }

    get showSecteurBadge() {
        return this.companyData && this.companyData.Secteur && this.companyData.Secteur !== 'Non renseigné';
    }

    get showVilleBadge() {
        return this.companyData && this.companyData.Ville && this.companyData.Ville !== 'Non renseigné';
    }

    get showDateCreationBadge() {
        return this.companyData && this.companyData.DateCreation && this.companyData.DateCreation !== 'Non renseigné';
    }

    get isValidResult() {
        return this.companyData != null && this.companyData.IsValid === 'true';
    }

    get notFoundMessage() {
        if (this.companyData != null && !this.isValidResult) {
            return 'Aucune information fiable trouvée pour ce fournisseur. Il est possible que ce nom ne corresponde pas à une entreprise connue publiquement.';
        }
        return '';
    }

    get showScoreRow() {
        return this.score > 0;
    }

    computeScore(data) {
        // If data is not valid, return 0 immediately
        if (data.IsValid === 'false') {
            return 0;
        }

        let score = 0;

        // Resume: +2 pts
        if (data.Resume && data.Resume !== 'Non renseigné') {
            score += 2;
        }

        // DateCreation: +1 pt, +1 bonus if > 10 years ago
        if (data.DateCreation && data.DateCreation !== 'Non renseigné') {
            score += 1;
            const yearMatch = data.DateCreation.match(/(\d{4})/);
            if (yearMatch) {
                const year = parseInt(yearMatch[1], 10);
                const currentYear = new Date().getFullYear();
                if (currentYear - year > 10) {
                    score += 1;
                }
            }
        }

        // Capital: +2 pts
        if (data.Capital && data.Capital !== 'Non renseigné') {
            score += 2;
        }

        // Employes: +1 pt, +1 bonus if > 500
        if (data.Employes && data.Employes !== 'Non renseigné') {
            score += 1;
            const employeeMatch = data.Employes.match(/(\d+)/);
            if (employeeMatch) {
                const employees = parseInt(employeeMatch[1], 10);
                if (employees > 500) {
                    score += 1;
                }
            }
        }

        // Secteur: +1 pt
        if (data.Secteur && data.Secteur !== 'Non renseigné') {
            score += 1;
        }

        // Ville: +1 pt
        if (data.Ville && data.Ville !== 'Non renseigné') {
            score += 1;
        }

        // DataQuality bonus
        if (data.DataQuality && data.DataQuality === 'high') {
            score += 1;
        }

        // Resume length bonus
        if (data.Resume && data.Resume !== 'Non renseigné' && data.Resume.length > 200) {
            score += 1;
        }

        // Siege bonus
        if (data.Siege && data.Siege !== 'Non renseigné') {
            score += 1;
        }

        // Apply maximum
        score = Math.min(score, 10);

        return score;
    }

    triggerFirstSearch() {
        this.isLoading = true;
        this.companyData = null;
        this.score = 0;
        this.fromCache = false;

        searchCompanyData({ accountId: this.recordId })
            .then((result) => {
                this.companyData = result;
                const computedScore = this.computeScore(result);
                this.score = computedScore;
                if (result.AI_LastSearchDate__c) {
                    this.lastSearchDate = new Date(result.AI_LastSearchDate__c).toLocaleDateString('fr-FR');
                }
                saveScore({ accountId: this.recordId, score: computedScore })
                    .catch((err) => console.error('Save score error:', err));
            })
            .catch((error) => {
                let errorMessage = 'Une erreur est survenue';
                if (error && error.body && error.body.message) {
                    errorMessage = error.body.message;
                }
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Erreur lors de la recherche',
                        message: errorMessage,
                        variant: 'error',
                    }),
                );
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleForceRefresh() {
        this.isLoading = true;
        this.companyData = null;
        this.score = 0;
        this.fromCache = false;

        searchCompanyData({ accountId: this.recordId })
            .then((result) => {
                this.companyData = result;
                const computedScore = this.computeScore(result);
                this.score = computedScore;
                if (result.AI_LastSearchDate__c) {
                    this.lastSearchDate = new Date(result.AI_LastSearchDate__c).toLocaleDateString('fr-FR');
                }
                saveScore({ accountId: this.recordId, score: computedScore })
                    .catch((err) => console.error('Save score error:', err));
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Succès',
                    message: 'Informations mises à jour depuis le web.',
                    variant: 'success'
                }));
            })
            .catch((error) => {
                let errorMessage = 'Une erreur est survenue';
                if (error && error.body && error.body.message) {
                    errorMessage = error.body.message;
                }
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Erreur lors de la recherche',
                    message: errorMessage,
                    variant: 'error'
                }));
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleCopyResume() {
        if (this.companyData && this.companyData.Resume !== 'Non renseigné') {
            navigator.clipboard.writeText(this.companyData.Resume)
                .then(() => {
                    this.resumeCopied = true;
                    setTimeout(() => {
                        this.resumeCopied = false;
                    }, 2500);
                })
                .catch(() => {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Erreur',
                        message: 'Impossible de copier le texte.',
                        variant: 'error'
                    }));
                });
        }
    }

}