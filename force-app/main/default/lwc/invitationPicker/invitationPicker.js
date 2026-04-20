import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import CATEGORY_FIELD from '@salesforce/schema/Account.Categorie_fournisseur__c';
import STATUS_FIELD from '@salesforce/schema/Appel_Offres__c.Status__c';
import getSuppliers from '@salesforce/apex/InvitationAOController.getSuppliers';
import getInvitedSuppliers from '@salesforce/apex/InvitationAOController.getInvitedSuppliers';
import saveInvitations from '@salesforce/apex/InvitationAOController.saveInvitations';
import deleteInvitation from '@salesforce/apex/InvitationAOController.deleteInvitation';

const COLUMNS = [
    { label: 'Nom Fournisseur', fieldName: 'Name', type: 'text', sortable: true },
    { label: 'Catégorie', fieldName: 'Categorie_fournisseur__c', type: 'text' },
    { label: 'Email', fieldName: 'EmailPrincipale__c', type: 'email' }
];

export default class InvitationPicker extends LightningElement {
    @api recordId;
    @track isInviteMode = false;
    @track invitedSuppliers = [];
    @track suppliers = [];
    @track searchKey = '';
    @track categoryValue = '';
    @track recordTypeId = '';
    @track selectedSuppliers = [];
    @track isLoading = false;
    @track isLoaded = false;
    @track pageNumber = 1;
    @track supplierPageNumber = 1;
    pageSize = 6;
    supplierPageSize = 12;
    
    columns = COLUMNS;
    wiredSuppliersResult;
    wiredInvitedResult;
    picklistValuesList = [];

    @wire(getRecord, { recordId: '$recordId', fields: [STATUS_FIELD] })
    aoRecord;

    get aoStatus() {
        return getFieldValue(this.aoRecord.data, STATUS_FIELD);
    }

    get isAOValide() {
        return this.aoStatus === 'AO Validé';
    }

    get isCreation() {
        return this.aoStatus === 'En cours de création';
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

    get recordTypeOptions() {
        if (!this.accountInfo.data) return [];
        const infos = this.accountInfo.data.recordTypeInfos;
        return [
            { label: 'Tous les types', value: '' },
            ...Object.keys(infos)
                .filter(id => infos[id].available && !infos[id].master)
                .map(id => ({ label: infos[id].name, value: id }))
        ];
    }

    get isFirstPage() { return this.pageNumber === 1; }
    get isLastPage() { return this.pageNumber >= this.totalPages; }

    get isFirstSupplierPage() { return this.supplierPageNumber === 1; }
    get isLastSupplierPage() { return this.supplierPageNumber >= this.totalSupplierPages; }

    handlePrevPage() { if (!this.isFirstPage) this.pageNumber--; }
    handleNextPage() { if (!this.isLastPage) this.pageNumber++; }

    handlePrevSupplierPage() { if (!this.isFirstSupplierPage) this.supplierPageNumber--; }
    handleNextSupplierPage() { if (!this.isLastSupplierPage) this.supplierPageNumber++; }

    async handleDeleteInvitation(event) {
        const invId = event.currentTarget.dataset.id;
        this.isLoading = true;
        try {
            await deleteInvitation({ invitationId: invId });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Succès',
                message: 'Invitation supprimée',
                variant: 'success'
            }));
            await refreshApex(this.wiredInvitedResult);
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur',
                message: error.body ? error.body.message : 'Une erreur est survenue',
                variant: 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }

    handleClearSelection() {
        this.selectedSuppliers = [];
        this.processSuppliers(this.suppliers);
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
            console.error('Error fetching picklist values', error);
        }
    }

    @wire(getInvitedSuppliers, { aoId: '$recordId' })
    wiredInvited(result) {
        this.wiredInvitedResult = result;
        if (result.data) {
            this.invitedSuppliers = result.data.map(inv => ({
                Id: inv.Id,
                SupplierId: inv.Fournisseur__c,
                Name: inv.Fournisseur__r.Name,
                Email: inv.Fournisseur__r.EmailPrincipale__c,
                Category: inv.Fournisseur__r.Categorie_fournisseur__c,
                Status: inv.Statut__c,
                Date: inv.date_d_invite__c ? new Intl.DateTimeFormat('fr-FR', {
                    day: '2-digit', month: '2-digit', year: 'numeric',
                    hour: '2-digit', minute: '2-digit'
                }).format(new Date(inv.date_d_invite__c)) : ''
            }));
            this.isLoaded = true;
            if (this.suppliers.length) {
                this.processSuppliers(this.suppliers);
            }
        } else if (result.error) {
            this.showToast('Erreur', 'Erreur lors du chargement des invitations', 'error');
        }
    }

    @wire(getSuppliers, { searchKey: '$searchKey', category: '$categoryValue', recordTypeId: '$recordTypeId' })
    wiredSuppliers(result) {
        this.wiredSuppliersResult = result;
        if (result.data) {
            this.processSuppliers(result.data);
        } else if (result.error) {
            this.showToast('Erreur', 'Erreur lors du chargement des fournisseurs', 'error');
        }
    }

    processSuppliers(data) {
        this.suppliers = data.map(s => {
            const isInvited = this.invitedSuppliers.some(inv => inv.SupplierId === s.Id);
            const isSelected = this.selectedSuppliers.some(sel => sel.Id === s.Id);
            return {
                ...s,
                isInvited: isInvited,
                isSelected: isSelected,
                cardClass: `doc-card ${isSelected ? 'selected' : ''} ${isInvited ? 'already-invited' : ''}`
            };
        });
    }

    toggleMode() {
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
        const supplierId = event.currentTarget.dataset.id;
        const supplier = this.suppliers.find(s => s.Id === supplierId);
        
        if (supplier.isInvited) {
            this.showToast('Info', 'Ce fournisseur est déjà invité à cet Appel d\'Offres.', 'info');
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
        const supplierId = event.currentTarget.dataset.id;
        this.selectedSuppliers = this.selectedSuppliers.filter(s => s.Id !== supplierId);
        this.processSuppliers(this.suppliers);
    }

    get selectedIds() {
        return this.selectedSuppliers.map(s => s.Id);
    }

    get selectedRowsCount() {
        return this.selectedSuppliers.length;
    }

    get isButtonDisabled() {
        return this.selectedSuppliers.length === 0 || this.isLoading;
    }

    handleSave() {
        this.isLoading = true;
        
        saveInvitations({ 
            aoId: this.recordId, 
            supplierIds: this.selectedIds 
        })
        .then(() => {
            const successMsg = this.isAOValide ? 'Les invitations ont été envoyées.' : 'Les invitations ont été préparées (En cours de création).';
            this.showToast('Succès', successMsg, 'success');
            this.selectedSuppliers = [];
            this.isInviteMode = false;
            return Promise.all([
                refreshApex(this.wiredSuppliersResult),
                refreshApex(this.wiredInvitedResult)
            ]);
        })
        .catch(error => {
            const msg = error.body ? error.body.message : error.message;
            this.showToast('Erreur', msg, 'error');
        })
        .finally(() => {
            this.isLoading = false;
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}