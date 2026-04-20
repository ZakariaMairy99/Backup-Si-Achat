import { LightningElement, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import Id from '@salesforce/user/Id';
import NAME_FIELD      from '@salesforce/schema/User.Name';
import FIRSTNAME_FIELD from '@salesforce/schema/User.FirstName';
import LASTNAME_FIELD  from '@salesforce/schema/User.LastName';
import getOpenTenders        from '@salesforce/apex/SupplierPortalController.getOpenTenders';
import getRestrictedTenders  from '@salesforce/apex/SupplierPortalController.getRestrictedTenders';
import getRecentSubmissions  from '@salesforce/apex/SupplierPortalController.getRecentSubmissions';
import updateInvitationStatus from '@salesforce/apex/SupplierPortalController.updateInvitationStatus';
import { NavigationMixin }   from 'lightning/navigation';
import basePath              from '@salesforce/community/basePath';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const HOURS_48  = 48 * 60 * 60 * 1000;
const DAYS_FR   = ['Dimanche','Lundi','Mardi','Mercredi','Jeudi','Vendredi','Samedi'];
const MONTHS_FR = ['janvier','février','mars','avril','mai','juin',
                   'juillet','août','septembre','octobre','novembre','décembre'];

const AO_LIST_PATH = 'appel-offres/Appel_Offres__c';
const SUBMISSION_LIST_PATH = 'soumission/Soumission__c/Default';

export default class PageAccueilFournisseur extends NavigationMixin(LightningElement) {

    _basePath = basePath;

    // ─── User ──────────────────────────────────────
    userId = Id;
    @track _userName      = '';
    @track _userFirstName = '';
    @track _userLastName  = '';

    @wire(getRecord, { recordId: '$userId', fields: [NAME_FIELD, FIRSTNAME_FIELD, LASTNAME_FIELD] })
    wiredUser({ data, error }) {
        if (data) {
            this._userName      = getFieldValue(data, NAME_FIELD)      || '';
            this._userFirstName = getFieldValue(data, FIRSTNAME_FIELD) || '';
            this._userLastName  = getFieldValue(data, LASTNAME_FIELD)  || '';
        } else if (error) {
            console.error('wiredUser error:', error);
        }
    }

    // ─── Raw data from Apex ────────────────────────
    @track _openTenders       = [];
    @track _restrictedTenders = [];
    @track recentSubmissions  = [];
    @track error;
    @track isLoadingOpen       = false;
    @track isLoadingRestricted = false;
    @track newAODismissed      = false;

    // BUG FIX 3 : wiredSubmissions sans paramètre userId → Apex doit
    // filtrer sur l'utilisateur courant côté serveur via UserInfo.getUserId()
    // Si votre Apex attend un userId explicite, passez '$userId' ici.
    @wire(getRecentSubmissions)
    wiredSubmissions({ data, error }) {
        if (data)  this.recentSubmissions = data;
        else if (error) console.error('wiredSubmissions error:', error);
    }

    connectedCallback() {
        this._loadOpenTenders();
        this._loadRestrictedTenders();
    }

    _loadOpenTenders() {
        this.isLoadingOpen = true;
        getOpenTenders()
            .then(r  => { this._openTenders = r || []; this.error = undefined; })
            .catch(e => { this.error = e; this._openTenders = []; })
            .finally(() => { this.isLoadingOpen = false; });
    }

    // BUG FIX 1 — AO restreints jamais affichés
    // CAUSE : getRestrictedTenders() côté Apex filtre probablement sur un RecordType
    // différent de celui utilisé pour les restreints de ce fournisseur, OU
    // le résultat est bien retourné mais isNew/urgentTenders ne les inclut pas.
    // FIX JS : on corrige tous les getters qui ignoraient _restrictedTenders.
    _loadRestrictedTenders() {
        this.isLoadingRestricted = true;
        getRestrictedTenders()
            .then(r => {
                this._restrictedTenders = r || [];
                // Log de débogage — à retirer en production
                console.log('[Debug] restrictedTenders count:', this._restrictedTenders.length);
                if (this._restrictedTenders.length > 0) {
                    console.log('[Debug] first restricted:', JSON.stringify(this._restrictedTenders[0]));
                }
            })
            .catch(e => {
                console.error('restricted error:', e);
                this._restrictedTenders = [];
            })
            .finally(() => { this.isLoadingRestricted = false; });
    }

    // ─── User display ──────────────────────────────
    get currentUserFirstName() {
        return this._userFirstName
            || (this._userName ? this._userName.split(' ')[0] : 'Utilisateur');
    }

    // ─── Greeting / Date ──────────────────────────
    get heroGreeting() {
        const h = new Date().getHours();
        if (h < 12) return 'Bonjour — Portail Fournisseur';
        if (h < 18) return 'Bon après-midi — Portail Fournisseur';
        return 'Bonsoir — Portail Fournisseur';
    }

    get heroSubtitle() {
        if (this.hasUrgentActions) {
            const n = this.urgentCount;
            return `Vous avez ${n} action${n > 1 ? 's urgentes' : ' urgente'} qui nécessite${n > 1 ? 'nt' : ''} votre attention immédiate.`;
        }
        return "Gérez vos appels d'offres, suivez vos soumissions et restez informé en temps réel.";
    }

    get currentDate() {
        const now = new Date();
        return `${DAYS_FR[now.getDay()]} ${now.getDate()} ${MONTHS_FR[now.getMonth()]} ${now.getFullYear()}`;
    }

    get currentTime() {
        return new Date().toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });
    }

    // ─── Compteurs globaux ─────────────────────────
    get openCount()       { return this._openTenders.length; }
    get restrictedCount() { return this._restrictedTenders.length; }

    // BUG FIX 2 — submissionsCount
    // AVANT : recentSubmissions.length → comptait TOUS les records retournés par Apex
    // FIX : compter uniquement les soumissions avec statut "Soumis" (envoyées)
    // Les brouillons sont comptés séparément dans draftCount
    get submissionsCount() {
        return this.recentSubmissions.filter(s =>
            s.Statut__c && s.Statut__c.toLowerCase() !== 'brouillon'
        ).length;
    }

    // ─── Preview : seulement les 3 premiers ───────
    get openTendersPreview()       { return this._openTenders.slice(0, 3); }
    get restrictedTendersPreview() { return this._restrictedTenders.slice(0, 3); }

    get hasTenders()           { return this._openTenders.length > 0; }
    get hasRestrictedTenders() { return this._restrictedTenders.length > 0; }
    get hasSubmissions()       { return this.recentSubmissions.length > 0; }

    get hasMoreOpen()       { return this._openTenders.length > 3; }
    get hasMoreRestricted() { return this._restrictedTenders.length > 3; }

    // ─── KPI : Brouillons ─────────────────────────
    // BUG FIX 4 — draftCount
    // AVANT : filtre strict === 'Brouillon' → échoue si la valeur Salesforce
    // est 'brouillon', 'Draft', 'En cours', etc.
    // FIX : comparaison insensible à la casse
    get draftCount() {
        return this.recentSubmissions.filter(s =>
            s.Statut__c && s.Statut__c.toLowerCase() === 'brouillon'
        ).length;
    }

    // ─── KPI : Urgents (deadline < 48h) ───────────
    // BUG FIX 5 — urgentTenders
    // AVANT : filtrait SEULEMENT _openTenders → les AO restreints urgents ignorés
    // FIX : combiner ouverts ET restreints pour le calcul d'urgence
    get urgentTenders() {
        const now = Date.now();
        const allAO = [...this._openTenders, ...this._restrictedTenders];
        return allAO.filter(ao => {
            const deadline = ao.tenderRecord?.Date_Limite_Reponse__c;
            if (!deadline) return false;
            const diff = new Date(deadline).getTime() - now;
            return diff > 0 && diff <= HOURS_48;
        });
    }
    get urgentCount()      { return this.urgentTenders.length; }
    get hasUrgentActions() { return this.urgentCount > 0; }

    // ─── Nouveaux AO (publiés récemment) ──────────
    // BUG FIX 6 — newTenders
    // AVANT : filtrait sur ao.isNew MAIS isNew peut ne pas être défini si l'Apex
    // ne retourne pas ce flag → newTenders toujours vide.
    // FIX : isNew est calculé côté JS à partir de la date de création (< 48h)
    // si le flag n'est pas présent dans la réponse Apex.
    get newTenders() {
        const now = Date.now();
        const allAO = [...this._openTenders, ...this._restrictedTenders];
        return allAO.filter(ao => {
            // Priorité 1 : utiliser le flag isNew retourné par l'Apex s'il existe
            if (ao.isNew !== undefined) return !!ao.isNew;
            // Priorité 2 : calculer à partir de la date de création
            const created = ao.tenderRecord?.CreatedDate;
            if (!created) return false;
            return (now - new Date(created).getTime()) <= HOURS_48;
        });
    }
    get hasNewTenders()   { return !this.newAODismissed && this.newTenders.length > 0; }
    get newTendersCount() { return this.newTenders.length; }
    get newTendersLabel() {
        const n = this.newTendersCount;
        return `${n} nouvel${n > 1 ? 'aux' : ''} appel${n > 1 ? 's' : ''} d'offres publié${n > 1 ? 's' : ''} récemment`;
    }

    handleDismissNewAO() { this.newAODismissed = true; }

    get pendingInvitationTenders() {
        return this._restrictedTenders.filter(ao => ao.invitationStatus === 'Invité');
    }

    get creationInvitationTenders() {
        return this._restrictedTenders.filter(ao => ao.invitationStatus === 'En cours de création');
    }

    get hasPendingInvitationActions() {
        return this.pendingInvitationTenders.length > 0;
    }

    get hasCreationInvitations() {
        return this.creationInvitationTenders.length > 0;
    }

    get hasAnyNotifications() {
        return this.hasPendingInvitationActions || this.hasCreationInvitations || this.hasNewTenders || this.hasUrgentActions;
    }

    async handleAcceptInvitationQuick(event) {
        const aoId = event.currentTarget.dataset.id;
        if (!aoId) return;
        await this._updateInvitationFromDashboard(aoId, 'Accepté', true);
    }

    async handleDeclineInvitationQuick(event) {
        const aoId = event.currentTarget.dataset.id;
        if (!aoId) return;
        await this._updateInvitationFromDashboard(aoId, 'Décliné', false);
    }

    async _updateInvitationFromDashboard(aoId, newStatus, navigateAfterAccept) {
        try {
            const updatedStatus = await updateInvitationStatus({ aoId, newStatus });
            this._restrictedTenders = this._restrictedTenders.map(ao => {
                if (ao.tenderRecord && ao.tenderRecord.Id === aoId) {
                    return { ...ao, invitationStatus: updatedStatus };
                }
                return ao;
            });

            if (updatedStatus === 'Décliné') {
                this._restrictedTenders = this._restrictedTenders.filter(ao => ao.tenderRecord && ao.tenderRecord.Id !== aoId);
            }

            this.dispatchEvent(new ShowToastEvent({
                title: 'Invitation mise à jour',
                message: updatedStatus === 'Accepté' ? 'Invitation acceptée.' : 'Invitation refusée.',
                variant: 'success'
            }));

            if (navigateAfterAccept && updatedStatus === 'Accepté') {
                this[NavigationMixin.Navigate]({
                    type: 'standard__webPage',
                    attributes: { url: this._aoDetailUrl(aoId) }
                });
            }
        } catch (error) {
            console.error('Invitation update error:', error);
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur',
                message: error?.body?.message || 'Impossible de mettre à jour l\'invitation.',
                variant: 'error'
            }));
        }
    }

    // ═══════════════════════════════════════════════
    // NAVIGATION — Experience Cloud
    // ═══════════════════════════════════════════════

    _aoListUrl(filter) {
        return `${this._basePath}/${AO_LIST_PATH}/${filter}`;
    }

    _aoDetailUrl(recordId) {
        return `${this._basePath}/appel-offres/${recordId}`;
    }

    _submissionListUrl() {
        return `${this._basePath}/${SUBMISSION_LIST_PATH}`;
    }

    handleViewAllOpen() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: this._aoListUrl('ouvert') }
        });
    }

    handleViewAllRestricted() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: this._aoListUrl('restreint') }
        });
    }

    handleNavigateToOpenAOList(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: this._aoDetailUrl(recordId) }
        });
    }

    handleNavigateToRestrictedAOList(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: this._aoDetailUrl(recordId) }
        });
    }

    handleNavigateToNewAO(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: this._aoDetailUrl(recordId) }
        });
    }

    handleNavigateToSubmission(event) {
        const submissionId = event.currentTarget.dataset.id;
        if (!submissionId) return;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: { name: 'Soumission_Detail_1__c' },
            state: { recordId: submissionId }
        });
    }

    handleViewAllSubmissions() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: this._submissionListUrl() }
        });
    }

    handleNavigateToBelWebsite() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: 'https://www.royalairmaroc.com/ma-fr' }
        });
    }
}