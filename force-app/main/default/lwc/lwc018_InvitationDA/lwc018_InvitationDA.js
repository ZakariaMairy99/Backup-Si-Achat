import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import CATEGORY_FIELD from '@salesforce/schema/Account.Categorie_fournisseur__c';

import getSuppliers from '@salesforce/apex/InvitationDAController.getSuppliers';
import getInvitedSuppliers from '@salesforce/apex/InvitationDAController.getInvitedSuppliers';
import getDemandeStatus from '@salesforce/apex/InvitationDAController.getDemandeStatus';
import getInvitationDocuments from '@salesforce/apex/InvitationDAController.getInvitationDocuments';
import saveInvitations from '@salesforce/apex/InvitationDAController.saveInvitations';
import deleteInvitation from '@salesforce/apex/InvitationDAController.deleteInvitation';
import markInvitationAsSeen from '@salesforce/apex/InvitationDAController.markInvitationAsSeen';

export default class Lwc018InvitationDA extends LightningElement {
    _recordId;

    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        this._recordId = value;
        if (value) {
            this.refreshInvitationLockState();
        }
    }

    @track isInviteMode = false;
    @track invitedSuppliers = [];
    @track suppliers = [];
    @track selectedSuppliers = [];
    @track searchKey = '';
    @track categoryValue = '';
    @track recordTypeId = '';
    @track isLoading = false;
    @track isLoaded = false;
    @track pageNumber = 1;
    @track supplierPageNumber = 1;

    @track isModalOpen = false;
    @track modalSupplierName = '';
    @track modalDocuments = [];
    @track activeInvitationId = null;
    @track demandeStatus = '';
    @track isInvitationLocked = true;

    pageSize = 6;
    supplierPageSize = 12;

    wiredSuppliersResult;
    wiredInvitedResult;
    picklistValuesList = [];
    invitationDocumentsById = {};
    escListenerAttached = false;

    connectedCallback() {
        this.handleGlobalKeydown = this.handleGlobalKeydown.bind(this);
    }

    disconnectedCallback() {
        this.detachEscListener();
    }

    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    accountInfo;

    @wire(getPicklistValues, {
        recordTypeId: '$accountInfo.data.defaultRecordTypeId',
        fieldApiName: CATEGORY_FIELD
    })
    wiredPicklistValues({ error, data }) {
        if (data) {
            this.picklistValuesList = data.values;
        } else if (error) {
            this.showToast('Erreur', 'Erreur lors du chargement des catégories', 'error');
        }
    }

    get folderCategories() {
        const allOption = {
            id: 'all',
            label: 'Tous les fournisseurs',
            icon: 'standard:groups',
            iconClass: 'blue-icon',
            cardClassName: `folder-card ${this.categoryValue === '' ? 'active' : ''}`
        };

        const cats = this.picklistValuesList.map(v => ({
            id: v.value,
            label: v.label,
            icon: 'standard:category',
            iconClass: 'blue-icon',
            cardClassName: `folder-card ${this.categoryValue === v.value ? 'active' : ''}`
        }));

        return [allOption, ...cats];
    }

    get recordTypeOptions() {
        if (!this.accountInfo.data) {
            return [];
        }

        const infos = this.accountInfo.data.recordTypeInfos;
        return [
            { label: 'Tous les types', value: '' },
            ...Object.keys(infos)
                .filter(id => infos[id].available && !infos[id].master)
                .map(id => ({ label: infos[id].name, value: id }))
        ];
    }

    get paginatedInvited() {
        const start = (this.pageNumber - 1) * this.pageSize;
        return this.invitedSuppliers.slice(start, start + this.pageSize);
    }

    get totalPages() {
        return Math.ceil(this.invitedSuppliers.length / this.pageSize) || 1;
    }

    get paginatedSuppliers() {
        const start = (this.supplierPageNumber - 1) * this.supplierPageSize;
        return this.suppliers.slice(start, start + this.supplierPageSize);
    }

    get totalSupplierPages() {
        return Math.ceil(this.suppliers.length / this.supplierPageSize) || 1;
    }

    get isFirstPage() {
        return this.pageNumber === 1;
    }

    get isLastPage() {
        return this.pageNumber >= this.totalPages;
    }

    get isFirstSupplierPage() {
        return this.supplierPageNumber === 1;
    }

    get isLastSupplierPage() {
        return this.supplierPageNumber >= this.totalSupplierPages;
    }

    get selectedRowsCount() {
        return Array.isArray(this.selectedSuppliers) ? this.selectedSuppliers.length : 0;
    }

    get invitedCount() {
        return Array.isArray(this.invitedSuppliers) ? this.invitedSuppliers.length : 0;
    }

    get hasInvitedSuppliers() {
        return this.invitedCount > 0;
    }

    get hasSuppliers() {
        return Array.isArray(this.suppliers) && this.suppliers.length > 0;
    }

    get hasSelectedSuppliers() {
        return Array.isArray(this.selectedSuppliers) && this.selectedSuppliers.length > 0;
    }

    get hasModalDocuments() {
        return Array.isArray(this.modalDocuments) && this.modalDocuments.length > 0;
    }

    get selectedIds() {
        return this.selectedSuppliers.map(s => s.Id);
    }

    get isButtonDisabled() {
        return this.selectedRowsCount === 0 || this.isLoading || this.isInvitationLocked;
    }

    async refreshInvitationLockState() {
        if (!this.recordId) {
            this.demandeStatus = '';
            this.isInvitationLocked = true;
            return;
        }

        try {
            const status = await getDemandeStatus({ demandeId: this.recordId });
            this.demandeStatus = status || '';
            this.isInvitationLocked = this.isLockedStatus(this.demandeStatus);
        } catch (error) {
            // Safe fallback: if status cannot be resolved, keep invitation actions locked.
            this.demandeStatus = '';
            this.isInvitationLocked = true;
        }
    }

    @wire(getInvitedSuppliers, { demandeId: '$recordId' })
    wiredInvited(result) {
        this.wiredInvitedResult = result;

        if (result.data) {
            this.invitedSuppliers = result.data.map(inv => ({
                Id: inv.Id,
                SupplierId: inv.Fournisseur__c,
                Name: inv.Fournisseur__r ? inv.Fournisseur__r.Name : '',
                Email: inv.Fournisseur__r ? inv.Fournisseur__r.EmailPrincipale__c : '',
                Category: inv.Fournisseur__r ? inv.Fournisseur__r.Categorie_fournisseur__c : '',
                Status: inv.Statut__c,
                seen: inv.seen__c,
                documentCount: 0,
                hasResponse: false,
                isViewDisabled: true,
                hasUnseenResponse: false,
                Date: inv.date_d_invite__c
                    ? new Intl.DateTimeFormat('fr-FR', {
                        day: '2-digit',
                        month: '2-digit',
                        year: 'numeric',
                        hour: '2-digit',
                        minute: '2-digit'
                    }).format(new Date(inv.date_d_invite__c))
                    : ''
            }));

            this.pageNumber = 1;
            this.isLoaded = true;

            if (this.suppliers.length) {
                this.processSuppliers(this.suppliers);
            }

            this.loadInvitationDocuments();
        } else if (result.error) {
            this.showToast('Erreur', 'Erreur lors du chargement des invitations', 'error');
        }
    }

    @wire(getSuppliers, { searchKey: '$searchKey', category: '$categoryValue', recordTypeId: '$recordTypeId' })
    wiredSuppliers(result) {
        this.wiredSuppliersResult = result;
        if (result.data) {
            this.processSuppliers(result.data);
            this.supplierPageNumber = 1;
        } else if (result.error) {
            this.showToast('Erreur', 'Erreur lors du chargement des fournisseurs', 'error');
        }
    }

    async loadInvitationDocuments() {
        const invitationIds = this.invitedSuppliers.map(inv => inv.Id);
        if (!invitationIds.length) {
            this.invitationDocumentsById = {};
            this.recomputeInvitedWithResponses();
            return;
        }

        try {
            const grouped = await getInvitationDocuments({ invitationIds });
            const safeGroups = Array.isArray(grouped) ? grouped : [];
            const byId = {};
            safeGroups.forEach(group => {
                if (!group || !group.invitationId) {
                    return;
                }
                byId[group.invitationId] = group.documents || [];
            });
            this.invitationDocumentsById = byId;
            this.recomputeInvitedWithResponses();
        } catch (error) {
            this.showToast('Erreur', 'Impossible de charger les devis fournisseurs', 'error');
        }
    }

    recomputeInvitedWithResponses() {
        this.invitedSuppliers = this.invitedSuppliers.map(inv => {
            const docs = this.invitationDocumentsById[inv.Id] || [];
            const hasResponse = docs.length > 0;
            return {
                ...inv,
                documentCount: docs.length,
                hasResponse,
                isViewDisabled: !hasResponse,
                hasUnseenResponse: hasResponse && !inv.seen
            };
        });
    }

    processSuppliers(data) {
        this.suppliers = data.map(supplier => {
            const isInvited = this.invitedSuppliers.some(inv => inv.SupplierId === supplier.Id);
            const isSelected = this.selectedSuppliers.some(sel => sel.Id === supplier.Id);
            return {
                ...supplier,
                isInvited,
                isSelected,
                cardClass: `doc-card ${isSelected ? 'selected' : ''} ${isInvited ? 'already-invited' : ''}`
            };
        });
    }

    toggleMode() {
        if (this.isInvitationLocked) {
            this.showToast('Action bloquee', 'Invitation impossible: la DA est validee, rejetee ou annulee.', 'warning');
            return;
        }
        this.isInviteMode = !this.isInviteMode;
        if (!this.isInviteMode) {
            refreshApex(this.wiredInvitedResult);
        }
    }

    handleFolderSelect(event) {
        const catId = event.currentTarget.dataset.id;
        this.categoryValue = catId === 'all' ? '' : catId;
        this.supplierPageNumber = 1;
    }

    handleSearchChange(event) {
        this.searchKey = event.target.value;
        this.supplierPageNumber = 1;
    }

    handleRecordTypeChange(event) {
        this.recordTypeId = event.detail.value;
        this.supplierPageNumber = 1;
    }

    handleToggleSupplier(event) {
        if (this.isInvitationLocked) {
            this.showToast('Action bloquee', 'Selection impossible: la DA est validee, rejetee ou annulee.', 'warning');
            return;
        }

        const supplierId = event.currentTarget.dataset.id;
        const supplier = this.suppliers.find(s => s.Id === supplierId);

        if (!supplier) {
            return;
        }

        if (supplier.isInvited) {
            this.showToast('Info', 'Ce fournisseur est deja invite a cette demande d\'achat.', 'info');
            return;
        }

        if (this.selectedSuppliers.some(s => s.Id === supplierId)) {
            this.selectedSuppliers = this.selectedSuppliers.filter(s => s.Id !== supplierId);
        } else {
            this.selectedSuppliers = [...this.selectedSuppliers, supplier];
        }

        this.processSuppliers(this.suppliers);
    }

    handleRemoveSelected(event) {
        if (this.isInvitationLocked) {
            return;
        }
        const supplierId = event.currentTarget.dataset.id;
        this.selectedSuppliers = this.selectedSuppliers.filter(s => s.Id !== supplierId);
        this.processSuppliers(this.suppliers);
    }

    handleClearSelection() {
        if (this.isInvitationLocked) {
            return;
        }
        this.selectedSuppliers = [];
        this.processSuppliers(this.suppliers);
    }

    handlePrevPage() {
        if (!this.isFirstPage) {
            this.pageNumber -= 1;
        }
    }

    handleNextPage() {
        if (!this.isLastPage) {
            this.pageNumber += 1;
        }
    }

    handlePrevSupplierPage() {
        if (!this.isFirstSupplierPage) {
            this.supplierPageNumber -= 1;
        }
    }

    handleNextSupplierPage() {
        if (!this.isLastSupplierPage) {
            this.supplierPageNumber += 1;
        }
    }

    async handleDeleteInvitation(event) {
        if (this.isInvitationLocked) {
            this.showToast('Action bloquee', 'Suppression impossible: la DA est validee, rejetee ou annulee.', 'warning');
            return;
        }

        const invitationId = event.currentTarget.dataset.id;
        this.isLoading = true;
        try {
            await deleteInvitation({ invitationId });
            this.showToast('Succes', 'Invitation supprimee', 'success');
            await refreshApex(this.wiredInvitedResult);
            await refreshApex(this.wiredSuppliersResult);
        } catch (error) {
            this.showToast('Erreur', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleSave() {
        if (this.isInvitationLocked) {
            this.showToast('Action bloquee', 'Invitation impossible: la DA est validee, rejetee ou annulee.', 'warning');
            return;
        }

        this.isLoading = true;

        saveInvitations({
            demandeId: this.recordId,
            supplierIds: this.selectedIds
        })
            .then(() => {
                this.showToast('Succes', 'Les invitations ont ete envoyees.', 'success');
                this.selectedSuppliers = [];
                this.isInviteMode = false;
                return Promise.all([
                    refreshApex(this.wiredSuppliersResult),
                    refreshApex(this.wiredInvitedResult)
                ]);
            })
            .catch(error => {
                this.showToast('Erreur', this.getErrorMessage(error), 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    async handleOpenResponse(event) {
        const invitationId = event.currentTarget.dataset.id;
        const invitation = this.invitedSuppliers.find(inv => inv.Id === invitationId);
        if (!invitation) {
            return;
        }

        this.activeInvitationId = invitationId;
        this.modalSupplierName = invitation.Name;
        this.modalDocuments = (this.invitationDocumentsById[invitationId] || []).map(doc => ({
            ...doc,
            key: `${invitationId}-${doc.contentDocumentId}`,
            openUrl: doc.previewUrl || doc.downloadUrl,
            iconName: this.getFileIconName(doc.fileType)
        }));
        this.isModalOpen = true;
        this.attachEscListener();

        if (invitation.hasUnseenResponse) {
            try {
                await markInvitationAsSeen({ invitationId });
                this.invitedSuppliers = this.invitedSuppliers.map(inv => {
                    if (inv.Id !== invitationId) {
                        return inv;
                    }
                    return {
                        ...inv,
                        seen: true,
                        hasUnseenResponse: false
                    };
                });
            } catch (error) {
                this.showToast('Erreur', this.getErrorMessage(error), 'error');
            }
        }
    }

    handleCloseModal() {
        this.isModalOpen = false;
        this.modalSupplierName = '';
        this.modalDocuments = [];
        this.activeInvitationId = null;
        this.detachEscListener();
    }

    handleGlobalKeydown(event) {
        if (event.key === 'Escape' && this.isModalOpen) {
            event.preventDefault();
            this.handleCloseModal();
        }
    }

    attachEscListener() {
        if (this.escListenerAttached) {
            return;
        }
        window.addEventListener('keydown', this.handleGlobalKeydown);
        this.escListenerAttached = true;
    }

    detachEscListener() {
        if (!this.escListenerAttached) {
            return;
        }
        window.removeEventListener('keydown', this.handleGlobalKeydown);
        this.escListenerAttached = false;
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

    getFileIconName(fileType) {
        const normalized = (fileType || '').toUpperCase();
        if (normalized === 'PDF') return 'doctype:pdf';
        if (normalized === 'DOC' || normalized === 'DOCX' || normalized === 'WORD_X') return 'doctype:word';
        if (normalized === 'XLS' || normalized === 'XLSX' || normalized === 'EXCEL_X') return 'doctype:excel';
        if (normalized === 'PPT' || normalized === 'PPTX' || normalized === 'PPT_X') return 'doctype:ppt';
        if (normalized === 'PNG' || normalized === 'JPG' || normalized === 'JPEG' || normalized === 'GIF') return 'doctype:image';
        if (normalized === 'ZIP') return 'doctype:zip';
        if (normalized === 'TXT') return 'doctype:txt';
        return 'doctype:attachment';
    }

    isLockedStatus(status) {
        const normalized = (status || '').toLowerCase();
        return normalized.includes('validation') || normalized.includes('valid') || normalized.includes('rejet') || normalized.includes('annul');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}