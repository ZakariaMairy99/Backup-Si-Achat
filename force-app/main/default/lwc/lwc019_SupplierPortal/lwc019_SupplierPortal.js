import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getSupplierInfo from '@salesforce/apex/SupplierInvitationPortalController.getSupplierInfo';
import getMyInvitations from '@salesforce/apex/SupplierInvitationPortalController.getMyInvitations';
import updateInvitationStatus from '@salesforce/apex/SupplierInvitationPortalController.updateInvitationStatus';
import uploadDocument from '@salesforce/apex/SupplierInvitationPortalController.uploadDocument';

export default class SupplierPortalInvitations extends LightningElement {
    @track supplierInfo = null;
    @track invitations = [];
    @track isLoading = false;
    @track isUploading = false;

    @track expandedInvitations = new Set();
    @track uploadingInvitations = new Set();

    wiredInvitationsResult;
    fileInput = null;
    currentUploadInvitationId = null;

    connectedCallback() {
        this.loadData();
    }

    async loadData() {
        this.isLoading = true;
        try {
            const [supplier, invitations] = await Promise.all([
                getSupplierInfo(),
                getMyInvitations()
            ]);
            this.supplierInfo = supplier;
            this.invitations = (invitations || []).map(inv => {
                const status = inv.status || 'En attente';
                const isClosed = status === 'Acceptée' || status === 'Refusée';
                const isUploading = this.uploadingInvitations.has(inv.invitationId);
                return {
                    ...inv,
                    isExpanded: false,
                    statusClass: this.computeStatusClass(status),
                    statusLabel: status,
                    acceptDisabled: isClosed,
                    refuseDisabled: isClosed,
                    hasDocuments: inv.uploadedDocuments && inv.uploadedDocuments.length > 0,
                    documentCount: inv.uploadedDocuments ? inv.uploadedDocuments.length : 0,
                    expandBtnClass: 'expand-btn',
                    isUploading,
                    uploadBtnClass: isUploading ? 'upload-btn uploading' : 'upload-btn'
                };
            });
        } catch (error) {
            this.showToast('Erreur', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleToggleExpand(event) {
        const invitationId = event.currentTarget.dataset.id;
        this.invitations = this.invitations.map(inv => {
            if (inv.invitationId !== invitationId) {
                return inv;
            }
            const isExpanded = !inv.isExpanded;
            return {
                ...inv,
                isExpanded,
                expandBtnClass: isExpanded ? 'expand-btn expanded' : 'expand-btn'
            };
        });
    }

    handleAccept(event) {
        const invitationId = event.currentTarget.dataset.id;
        this.updateStatus(invitationId, 'Acceptée');
    }

    handleRefuse(event) {
        const invitationId = event.currentTarget.dataset.id;
        this.updateStatus(invitationId, 'Refusée');
    }

    async updateStatus(invitationId, newStatus) {
        this.isLoading = true;
        const confirmAction = confirm(`Etes-vous sur de vouloir ${newStatus === 'Acceptée' ? 'accepter' : 'refuser'} cette invitation ?`);

        if (!confirmAction) {
            this.isLoading = false;
            return;
        }

        try {
            await updateInvitationStatus({ invitationId, newStatus });
            this.showToast('Succes', `Invitation ${newStatus}`, 'success');
            await this.loadData();
        } catch (error) {
            this.showToast('Erreur', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleUploadClick(event) {
        this.currentUploadInvitationId = event.currentTarget.dataset.id;
        const fileInput = this.template.querySelector(`input[data-id="${this.currentUploadInvitationId}"]`);
        if (fileInput) {
            fileInput.click();
        }
    }

    async handleFileChange(event) {
        if (!event.target.files || event.target.files.length === 0) {
            return;
        }

        const file = event.target.files[0];
        const invitationId = this.currentUploadInvitationId;

        if (!invitationId) {
            this.showToast('Erreur', 'Invitation non identifice', 'error');
            return;
        }

        this.isUploading = true;
        this.uploadingInvitations.add(invitationId);
        this.updateUploadingState();

        try {
            const base64Content = await this.fileToBase64(file);
            await uploadDocument({
                invitationId,
                fileName: file.name,
                base64Content
            });

            this.showToast('Succes', 'Fichier charge avec succes', 'success');
            await this.loadData();
        } catch (error) {
            this.showToast('Erreur', this.getErrorMessage(error), 'error');
        } finally {
            this.isUploading = false;
            this.uploadingInvitations.delete(invitationId);
            this.updateUploadingState();
            event.target.value = '';
        }
    }

    updateUploadingState() {
        this.invitations = this.invitations.map(inv => {
            const isUploading = this.uploadingInvitations.has(inv.invitationId);
            return {
                ...inv,
                isUploading,
                uploadBtnClass: isUploading ? 'upload-btn uploading' : 'upload-btn'
            };
        });
    }

    fileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                const base64String = reader.result.split(',')[1];
                resolve(base64String);
            };
            reader.onerror = () => {
                reject(new Error('Erreur lors de la lecture du fichier'));
            };
            reader.readAsDataURL(file);
        });
    }

    computeStatusClass(status) {
        switch (status) {
            case 'Acceptée':
                return 'status-accepted';
            case 'Refusée':
                return 'status-refused';
            case 'Invité':
                return 'status-invited';
            default:
                return 'status-default';
        }
    }

    getErrorMessage(error) {
        if (error && error.body && error.body.message) {
            return error.body.message;
        }
        if (error && error.message) {
            return error.message;
        }
        return 'Une erreur est survenue';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}