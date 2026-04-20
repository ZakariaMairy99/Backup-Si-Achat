import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRestrictedRfqDetails from '@salesforce/apex/SupplierPortalController.getRestrictedRfqDetails';
import getRestrictedRfqFiles from '@salesforce/apex/SupplierPortalController.getRestrictedRfqFiles';
import uploadRestrictedRfqFile from '@salesforce/apex/SupplierPortalController.uploadRestrictedRfqFile';
import updateRestrictedRfqInvitationStatus from '@salesforce/apex/SupplierPortalController.updateRestrictedRfqInvitationStatus';

export default class RfqRestrictedConsultationDetail extends NavigationMixin(LightningElement) {
    @api recordId;
    @api acceptedFormats = '.pdf';

    @track rfq;
    @track invitationStatus;
    @track files = [];
    @track isLoading = true;
    @track error;
    @track isUploading = false;
    @track uploadProgress = 0;
    @track uploadingFileName = '';
    @track uploadingExtension = '';
    @track selectedFileName = '';
    @track selectedFile = null;

    wiredDetailsResult;
    wiredFilesResult;
    uploadTimer;

    @wire(CurrentPageReference)
    getPageReferenceState(currentPageReference) {
        if (!currentPageReference) return;
        const stateId = currentPageReference.state?.recordId || currentPageReference.state?.c__recordId;
        const attrId = currentPageReference.attributes?.recordId;
        this.recordId = this.recordId || stateId || attrId;
    }

    @wire(getRestrictedRfqDetails, { rfqId: '$recordId' })
    wiredDetails(result) {
        this.wiredDetailsResult = result;
        const { data, error } = result;

        if (data) {
            this.rfq = data.rfqRecord;
            this.invitationStatus = data.invitationStatus;
            this.error = undefined;
            this.isLoading = false;
        } else if (error) {
            this.error = error;
            this.rfq = undefined;
            this.isLoading = false;
        }
    }

    @wire(getRestrictedRfqFiles, { rfqId: '$recordId' })
    wiredFiles(result) {
        this.wiredFilesResult = result;
        const { data, error } = result;
        if (data) {
            this.files = data.map((f) => ({
                ...f,
                iconName: this.resolveIcon(f.fileExtension),
                formattedSize: this.formatBytes(f.contentSize),
                fileExtensionUpper: (f.fileExtension || 'FILE').toUpperCase()
            }));
        } else if (error) {
            this.files = [];
        }
    }

    get hasFiles() {
        return this.files && this.files.length > 0;
    }

    get invitationLabel() {
        if (this.invitationStatus === 'Accepté') return 'Invitation acceptée';
        if (this.invitationStatus === 'Décliné') return 'Invitation refusée';
        return 'Invitation envoyée';
    }

    get invitationClass() {
        if (this.invitationStatus === 'Accepté') return 'status-pill accepted';
        if (this.invitationStatus === 'Décliné') return 'status-pill declined';
        return 'status-pill pending';
    }

    get createdDateLabel() {
        if (!this.rfq?.CreatedDate) return '-';
        return new Date(this.rfq.CreatedDate).toLocaleString('fr-FR', {
            day: '2-digit',
            month: 'long',
            year: 'numeric',
            hour: '2-digit',
            minute: '2-digit'
        });
    }

    get createdDateShort() {
        if (!this.rfq?.CreatedDate) return '-';
        return new Date(this.rfq.CreatedDate).toLocaleDateString('fr-FR', {
            day: '2-digit',
            month: '2-digit',
            year: 'numeric'
        });
    }

    get uploadBtnLabel() {
        return this.hasFiles ? 'Ajouter un autre fichier' : 'Choisir un fichier';
    }

    get showInvitationActions() {
        return this.invitationStatus === 'Invité';
    }

    get canUploadFiles() {
        return this.invitationStatus === 'Accepté';
    }

    get invitationStatusLabel() {
        if (this.invitationStatus === 'Accepté') return 'Invitation acceptée';
        if (this.invitationStatus === 'Décliné') return 'Invitation refusée';
        return 'Invitation en attente';
    }

    get progressBarClass() {
        if (this.uploadProgress >= 100) return 'prog-bar w100';
        if (this.uploadProgress >= 80) return 'prog-bar w80';
        if (this.uploadProgress >= 60) return 'prog-bar w60';
        if (this.uploadProgress >= 40) return 'prog-bar w40';
        if (this.uploadProgress >= 20) return 'prog-bar w20';
        return 'prog-bar w0';
    }

    handleUploadClick() {
        const input = this.template.querySelector('.hidden-input');
        if (input) {
            input.click();
        }
    }

    handleDragOver(event) {
        event.preventDefault();
        event.currentTarget.classList.add('drag-over');
    }

    handleDragLeave(event) {
        event.currentTarget.classList.remove('drag-over');
    }

    handleDrop(event) {
        event.preventDefault();
        event.currentTarget.classList.remove('drag-over');
    }

    async handleAcceptInvitation() {
        await this.updateInvitationDecision('Accepté');
    }

    async handleDeclineInvitation() {
        await this.updateInvitationDecision('Décliné');
    }

    async updateInvitationDecision(newStatus) {
        if (!this.recordId) return;
        this.isLoading = true;
        try {
            const status = await updateRestrictedRfqInvitationStatus({ rfqId: this.recordId, newStatus });
            this.invitationStatus = status;
            this.dispatchEvent(new ShowToastEvent({
                title: 'Invitation mise à jour',
                message: status === 'Accepté' ? 'Vous pouvez maintenant charger votre devis.' : 'Vous avez refusé cette invitation.',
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

    handleFileSelected(event) {
        const file = event.target.files?.[0];
        if (!file) return;

        if (file.size > 2800000) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Fichier trop volumineux',
                message: 'Le fichier dépasse la taille recommandée. Utilisez un PDF plus léger (<= 2.8 MB).',
                variant: 'warning'
            }));
            event.target.value = '';
            return;
        }

        this.selectedFile = file;
        this.selectedFileName = file.name;
        this.uploadingFileName = file.name;
        this.uploadingExtension = (file.name || 'PDF').split('.').pop().toUpperCase();
        this.uploadProgress = 0;
        this.isUploading = true;

        if (this.uploadTimer) {
            clearInterval(this.uploadTimer);
        }

        this.uploadTimer = setInterval(() => {
            this.uploadProgress = Math.min(this.uploadProgress + 15, 90);
        }, 120);

        this._readFileAsBase64(file)
            .then((base64Data) => {
                return uploadRestrictedRfqFile({
                    rfqId: this.recordId,
                    fileName: file.name,
                    base64Data,
                    mimeType: file.type || 'application/pdf'
                });
            })
            .then(() => {
                if (this.uploadTimer) {
                    clearInterval(this.uploadTimer);
                    this.uploadTimer = null;
                }
                this.uploadProgress = 100;
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Devis ajouté',
                    message: 'Le fichier a été créé et lié à la consultation.',
                    variant: 'success'
                }));
                return refreshApex(this.wiredFilesResult);
            })
            .catch((error) => {
                if (this.uploadTimer) {
                    clearInterval(this.uploadTimer);
                    this.uploadTimer = null;
                }
                const message = error?.body?.message || error?.message || 'L\'upload a échoué.';
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Erreur upload',
                    message,
                    variant: 'error'
                }));
            })
            .finally(() => {
                setTimeout(() => {
                    this.isUploading = false;
                    this.uploadProgress = 0;
                }, 600);
                event.target.value = '';
            });
    }

    _readFileAsBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                const result = reader.result;
                if (!result || !result.includes(',')) {
                    reject(new Error('Le fichier n\'a pas pu être lu en base64.'));
                    return;
                }
                resolve(result.split(',')[1]);
            };
            reader.onerror = (error) => reject(error);
            reader.readAsDataURL(file);
        });
    }

    disconnectedCallback() {
        if (this.uploadTimer) {
            clearInterval(this.uploadTimer);
            this.uploadTimer = null;
        }
    }

    handleOpenFile(event) {
        const docId = event.currentTarget.dataset.id;
        if (!docId) return;

        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/sfc/servlet.shepherd/document/download/${docId}`
            }
        });
    }

    resolveIcon(ext) {
        const fileExt = (ext || '').toLowerCase();
        if (fileExt === 'pdf') return 'doctype:pdf';
        if (['doc', 'docx'].includes(fileExt)) return 'doctype:word';
        if (['xls', 'xlsx'].includes(fileExt)) return 'doctype:excel';
        if (['jpg', 'jpeg', 'png'].includes(fileExt)) return 'doctype:image';
        return 'doctype:attachment';
    }

    formatBytes(bytes, decimals = 2) {
        if (!bytes || bytes === 0) return '0 Bytes';
        const k = 1024;
        const dm = decimals < 0 ? 0 : decimals;
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return `${parseFloat((bytes / Math.pow(k, i)).toFixed(dm))} ${sizes[i]}`;
    }
}