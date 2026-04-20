import { LightningElement, api, wire, track } from 'lwc';
import getAODetails from '@salesforce/apex/SupplierPortalController.getAODetails';
import getAttachedDocuments from '@salesforce/apex/SupplierPortalController.getAttachedDocuments';
import getOrCreateSubmission from '@salesforce/apex/SupplierPortalController.getOrCreateSubmission';
import updateInvitationStatus from '@salesforce/apex/SupplierPortalController.updateInvitationStatus';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import isGuest from '@salesforce/user/isGuest';
import LightningAlert from 'lightning/alert';

export default class TenderDetailCockpit extends NavigationMixin(LightningElement) {
    _recordId;
    @api 
    get recordId() { return this._recordId; }
    set recordId(value) {
        this._recordId = value;
        if (value) {
            this.loadFiles();
        }
    }

    @track isParticipated = false;
    @track submissionId;
    @track submissionDate;
    @track isLoading = false;
    @track tender;
    @track files = [];
    @track error;
    @track invitationStatus;

    // ── Compteur dynamique ──
    @track countdownDisplay = '—';
    _countdownInterval;

    loadFiles() {
        getAttachedDocuments({ parentId: this._recordId })
            .then(data => { this.wiredFiles({ data }); })
            .catch(error => { this.wiredFiles({ error }); });
    }

    wiredFiles({ error, data }) {
        if (data) {
            this.files = data.map(doc => {
                let iconName = 'doctype:attachment';
                const ext = doc.FileExtension ? doc.FileExtension.toLowerCase() : '';
                if (ext === 'pdf') iconName = 'doctype:pdf';
                else if (['jpg', 'png', 'jpeg'].includes(ext)) iconName = 'doctype:image';
                else if (['doc', 'docx'].includes(ext)) iconName = 'doctype:word';
                return {
                    ...doc,
                    iconName,
                    formattedSize: this.formatBytes(doc.ContentSize)
                };
            });
        } else if (error) {
            console.error('Error fetching files:', error);
        }
    }

    @wire(getAODetails, { recordId: '$recordId' })
    wiredTender({ error, data }) {
        if (data) {
            this.tender = data.tenderRecord;
            this.isParticipated = data.isSubmitted;
            this.submissionId = data.submissionId;
            this.submissionDate = data.submissionDate;
            this.invitationStatus = data.invitationStatus;
            this.error = undefined;
            // Lancer le compteur dès que les données sont disponibles
            this._startCountdown();
        } else if (error) {
            this.error = error;
            console.error('Erreur wiredTender :', error);
        }
    }

    // ── Démarre le compteur et le rafraîchit chaque minute ──
    _startCountdown() {
        this._updateCountdown();
        this._clearCountdown();
        this._countdownInterval = setInterval(() => {
            this._updateCountdown();
        }, 60000); // mise à jour toutes les minutes
    }

    _updateCountdown() {
        if (!this.tender || !this.tender.Date_Limite_Reponse__c) {
            this.countdownDisplay = '—';
            return;
        }
        const now = new Date();
        const deadline = new Date(this.tender.Date_Limite_Reponse__c);
        const diffMs = deadline - now;

        if (diffMs <= 0) {
            this.countdownDisplay = 'Clôturé';
            this._clearCountdown();
            return;
        }

        const totalHours = Math.floor(diffMs / (1000 * 60 * 60));
        const days = Math.floor(totalHours / 24);
        const hours = totalHours % 24;

        const dayLabel = days > 1 ? 'jours' : 'jour';
        const hourLabel = hours > 1 ? 'heures' : 'heure';
        this.countdownDisplay = `${days} ${dayLabel} et ${hours} ${hourLabel}`;
    }

    _clearCountdown() {
        if (this._countdownInterval) {
            clearInterval(this._countdownInterval);
            this._countdownInterval = null;
        }
    }

    // Nettoyage à la destruction du composant
    disconnectedCallback() {
        this._clearCountdown();
    }

    // ── Formatage date + heure en français ──
    formatDateTime(isoString) {
        if (!isoString) return '—';
        const date = new Date(isoString);
        return date.toLocaleString('fr-FR', {
            day: '2-digit',
            month: 'long',
            year: 'numeric',
            hour: '2-digit',
            minute: '2-digit'
        });
    }

    get formattedPublicationDate() {
        return this.formatDateTime(this.tender && this.tender.Date_Publication__c);
    }

    get formattedDeadlineDate() {
        return this.formatDateTime(this.tender && this.tender.Date_Limite_Reponse__c);
    }

    get formattedSubmissionDate() {
        return this.formatDateTime(this.submissionDate);
    }

    // ── Countdown urgency class ──
    get countdownUrgent() {
        if (!this.tender || !this.tender.Date_Limite_Reponse__c) return false;
        const diffMs = new Date(this.tender.Date_Limite_Reponse__c) - new Date();
        return diffMs > 0 && diffMs < 3 * 24 * 60 * 60 * 1000; // moins de 3 jours
    }

    get countdownClass() {
        return this.countdownUrgent ? 'countdown-value countdown-urgent' : 'countdown-value';
    }

    // ── Participate handlers ──
    handlePreview(event) {
        const docId = event.target.dataset.id;
        const file = this.files.find(f => f.ContentDocumentId === docId);
        if (file && file.pdfPreviewUrl) window.open(file.pdfPreviewUrl, '_blank');
    }
     

    handleDownload(event) {
        const docId = event.target.dataset.id;
        const file = this.files.find(f => f.ContentDocumentId === docId);
        if (file && file.pdfDownloadUrl) window.open(file.pdfDownloadUrl, '_blank');
    }

    async handleParticipate() {
        if (isGuest) {
            await LightningAlert.open({
                message: 'Connexion requise pour participer',
                theme: 'info',
                label: 'Information'
            });
            this[NavigationMixin.Navigate]({
                type: 'comm__namedPage',
                attributes: { name: 'Login' }
            });
            return;
        }
        if (!this.recordId) return;
        if (!this.canParticipate) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Accès refusé',
                message: 'Vous devez accepter l\'invitation pour participer à cet appel d\'offres restreint.',
                variant: 'warning'
            }));
            return;
        }
        if (this.isParticipated && this.submissionId) {
            this.navigateToSubmission(this.submissionId, 'Soumission_Detail_1__c');
            return;
        }
        this.isLoading = true;
        getOrCreateSubmission({ aoId: this.recordId })
            .then(resultId => {
                this.navigateToSubmission(resultId, 'Ma_soumission__c');
            })
            .catch(error => {
                console.error('Error creating submission:', error);
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Erreur',
                    message: error?.body?.message || 'Impossible de créer la soumission.',
                    variant: 'error'
                }));
            })
            .finally(() => { this.isLoading = false; });
    }

    async handleAcceptInvitation() {
        await this.updateInvitationDecision('Accepté');
    }

    async handleDeclineInvitation() {
        await this.updateInvitationDecision('Décliné');
    }

    async updateInvitationDecision(newStatus) {
        if (!this.recordId || !this.isRestrictedTender) return;
        this.isLoading = true;
        try {
            const status = await updateInvitationStatus({ aoId: this.recordId, newStatus });
            this.invitationStatus = status;
            this.dispatchEvent(new ShowToastEvent({
                title: 'Invitation mise à jour',
                message: status === 'Accepté' ? 'Vous pouvez maintenant participer à cet AO.' : 'Vous avez refusé cette invitation.',
                variant: 'success'
            }));
        } catch (error) {
            console.error('Error updating invitation status:', error);
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur',
                message: error?.body?.message || 'Impossible de mettre à jour le statut de l\'invitation.',
                variant: 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }

    navigateToSubmission(submissionId, pageName) {
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: { name: pageName },
            state: { recordId: submissionId }
        });
    }

    formatBytes(bytes, decimals = 2) {
        if (!bytes || bytes === 0) return '0 Bytes';
        const k = 1024;
        const dm = decimals < 0 ? 0 : decimals;
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return parseFloat((bytes / Math.pow(k, i)).toFixed(dm)) + ' ' + sizes[i];
    }

    get badgeLabel() {
        if (this.tender && this.tender.RecordType) {
            const name = this.tender.RecordType.Name;
            if (name === 'pfe') return 'Appel d\'offres ouvert';
            if (name === 'Hors cadre') return 'Hors cadre';
            return name;
        }
        return 'Appel d\'offres';
    }

    // ── Label du bouton avec emoji ──
    get participateBtnLabel() {
        if (!this.tender) return 'Chargement...';
        return this.isParticipated ? 'Voir ma soumission' : 'Manifester mon intérêt';
    }

    get heroSubtitle() {
        if (!this.tender) return '';

        const category = this.tender.Category__c;
        const type = this.badgeLabel;

        if (category) {
            return `${type} - ${category}`;
        }

        return `${type} - Dossier en cours de consultation`;
    }

    // Plus d'icône SLDS — on utilise l'emoji dans le label
    get participateBtnIcon() {
        return undefined;
    }

    get participateBtnVariant() {
        return this.isParticipated ? 'neutral' : 'brand';
    }

    get showParticipateButton() {
        return this.tender && this.tender.Status__c === 'Publié' && this.canParticipate;
    }

    get isRestrictedTender() {
        return this.tender && this.tender.RecordType && this.tender.RecordType.DeveloperName === 'Appel_d_offres_restreint';
    }

    get canParticipate() {
        if (!this.isRestrictedTender) return true;
        return this.invitationStatus === 'Accepté';
    }

    get showInvitationActions() {
        if (!this.tender || this.tender.Status__c !== 'Publié' || !this.isRestrictedTender) return false;
        return this.invitationStatus === 'Invité';
    }

    get invitationDeclined() {
        return this.isRestrictedTender && this.invitationStatus === 'Décliné';
    }

    get invitationStatusLabel() {
        if (!this.isRestrictedTender) return '';
        if (this.invitationStatus === 'Accepté') return 'Invitation acceptée';
        if (this.invitationStatus === 'Décliné') return 'Invitation refusée';
        return 'Invitation en attente';
    }
}