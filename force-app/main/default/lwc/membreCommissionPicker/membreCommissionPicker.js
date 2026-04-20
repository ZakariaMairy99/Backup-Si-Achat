import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { getRecordNotifyChange } from 'lightning/uiRecordApi'; 

// Apex Methods
import getAppelComitesData from '@salesforce/apex/MembreCommissionController.getAppelComitesData';
import getMembersModalData from '@salesforce/apex/MembreCommissionController.getMembersModalData';
import createComite from '@salesforce/apex/MembreCommissionController.createComite';
import deleteComite from '@salesforce/apex/MembreCommissionController.deleteComite';
import updateComiteDate from '@salesforce/apex/MembreCommissionController.updateComiteDate';
import upsertMembers from '@salesforce/apex/MembreCommissionController.upsertMembers';
import deleteMembers from '@salesforce/apex/MembreCommissionController.deleteMembers'; 
import getPicklistValues from '@salesforce/apex/MembreCommissionController.getPicklistValues';
import lockSession from '@salesforce/apex/MembreCommissionController.lockSession';
import ensureComitesStartedIfDue from '@salesforce/apex/MembreCommissionController.ensureComitesStartedIfDue';
import advanceAoPhaseIfAllClosed from '@salesforce/apex/MembreCommissionController.advanceAoPhaseIfAllClosed';
import resendExpiredCodes from '@salesforce/apex/MembreCommissionController.resendExpiredCodes';

export default class MembreCommissionPicker extends NavigationMixin(LightningElement) {
    @api commissionId;
    _recordId;

    @api
    get recordId() { return this._recordId; }
    set recordId(value) {
        this._recordId = value;
        if (value) this.ensureAndLoadComites();
    }

    @api availableRoles; 
    @api availableComiteRecordTypes; 

    @track comites = [];
    @track isLoading = false;
    
    // Main Data
    @track aoPhase = null;
    @track showAdvancePhaseButton = false;
    @track singleInstanceStatus = {};
    @track isAdvancingPhase = false;
    
    // Modals
    showCreateModal = false;
    showEditModal = false;
    showMembersModal = false;
    
    // Create/Edit State
    selectedComiteRecordType;
    comiteDate;
    comiteTime;
    editComiteId = null;
    editComiteName = null;
    
    // Members State
    @track members = [];
    currentComiteId = null;
    isOuvertureSession = false;
    deletedMemberIds = [];

    connectedCallback() {
        this.loadRolePicklist();
    }

    // --- MEMBER MANAGEMENT LOGIC ---

    async openMembersModal(comiteId) {
        this.currentComiteId = comiteId;
        this.deletedMemberIds = []; 
        const comite = this.comites.find(c => c.Id === comiteId);
        this.isOuvertureSession = (comite?.recordTypeName || '').toLowerCase().includes('ouverture');
        
        this.showMembersModal = true;
        this.isLoading = true;
        try {
            const data = await getMembersModalData({ comiteId: comiteId });

            this.members = data.existingMembers.map((m, i) => {
                return {
                    Id: m.Id,
                    _key: m.Id || `m_${i}`,
                    recordId: m.Contact_Externe__c,
                    role: m.Role__c,
                    hasKeys: m.hasKeys__c
                };
            });

            if (this.members.length === 0) this.addMemberRow();
        } catch (err) {
            console.error(err);
            this.showToast('Erreur', 'Impossible de charger les membres', 'error');
            this.showMembersModal = false;
        } finally { this.isLoading = false; }
    }

    addMemberRow() { 
        this.members = [...this.members, { 
            Id: null, 
            _key: `new_${Date.now()}`, 
            recordId: null,
            role: null, 
            hasKeys: false
        }]; 
    }

    // --- NEW CONTACT LOGIC (STANDARD) ---
    createNewContact() {
        // Opens the Standard "New Contact" Modal
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Contact',
                actionName: 'new'
            }
        });
        // Note: After saving the contact in standard modal, user will need to search for it in the lookup.
    }

    handleLookupChange(e) {
        const idx = e.target.dataset.index;
        const val = e.detail.value;
        this.members[idx].recordId = (Array.isArray(val) && val.length > 0) ? val[0] : val;
    }

    handleMemberRoleChange(e) { this.members[e.target.dataset.index].role = e.detail.value; }
    handleMemberHasKeysChange(e) { this.members[e.target.dataset.index].hasKeys = e.target.checked; }

    handleRemoveMemberClick(e) { 
        const idx = parseInt(e.currentTarget.dataset.index, 10);
        const m = this.members[idx];
        if (m.Id) this.deletedMemberIds.push(m.Id);
        this.members = this.members.filter((_, i) => i !== idx);
    }

    async saveMembers() {
        const valid = this.members.filter(m => m.recordId && m.role);
        if (valid.length === 0 && this.deletedMemberIds.length === 0) {
             this.showToast('Info', 'Aucune modification.', 'info');
             return;
        }
        
        this.isLoading = true;
        try {
            if (this.deletedMemberIds.length > 0) {
                await deleteMembers({ memberIds: this.deletedMemberIds });
            }

            const payload = valid.map(m => ({ 
                Id: m.Id,
                type: 'Contact',
                recordId: m.recordId,
                role: m.role, 
                hasKeys: m.hasKeys 
            }));
            
            if (payload.length > 0) {
                await upsertMembers({ comiteId: this.currentComiteId, members: payload });
            }
            
            this.deletedMemberIds = []; 
            this.showToast('Succès', 'Membres enregistrés', 'success');
            this.showMembersModal = false;
            this.loadComites(false);
        } catch (err) { 
            this.showToast('Erreur', err?.body?.message || err.message, 'error'); 
        } finally { 
            this.isLoading = false; 
        }
    }

    // --- MAIN DATA LOADING (Same as before) ---
    async ensureAndLoadComites() {
        try { await ensureComitesStartedIfDue({ appelOffresId: this._recordId }); } catch (e) { /* silent */ }
        await this.loadComites(false); 
    }

    async loadComites(isBackground = false) {
        if (!this._recordId) return;
        if (!isBackground) this.isLoading = true;

        try {
            const data = await getAppelComitesData({ appelOffresId: this._recordId });
            this.aoPhase = data.aoPhase;
            
            if (!this.isAdvancingPhase) {
                const next = this.getNextPhase(data.aoPhase);
                this.showAdvancePhaseButton = data.areCurrentPhaseComitesClosed && next != null;
            }
            
            this.singleInstanceStatus = {
                hasOuvertureTechnique: data.hasOuvertureTechnique,
                hasOuvertureFinanciere: data.hasOuvertureFinanciere
            };
            
            const today = new Date();
            today.setHours(0, 0, 0, 0); 

            this.comites = (data.comites || []).map(c => {
                const typeName = (c.recordTypeName || '').toLowerCase();
                const isTech = typeName.includes('technique');
                const isFin = typeName.includes('financier');
                const isAdj = typeName.includes('adjudication');
                
                let seanceDate = c.dateSeance ? new Date(c.dateSeance) : null;
                let daysDiff = null;
                if (seanceDate) {
                    const dateOnly = new Date(seanceDate);
                    dateOnly.setHours(0, 0, 0, 0);
                    daysDiff = Math.ceil((dateOnly.getTime() - today.getTime()) / (1000 * 60 * 60 * 24)); 
                }

                let isEditable = (c.etatSeance === 'Planifiée');
                let isLocked = (c.etatSeance === 'Verrouillée');
                let isFinished = (c.etatSeance === 'Terminée' || c.etatSeance === 'Clôturée');
                let isInProgress = (c.etatSeance === 'En cours');

                let timeBadge = { label: 'Date non définie', class: 'status-badge badge-error' };
                if (isFinished) timeBadge = { label: '✓ Terminée', class: 'status-badge badge-success' };
                else if (isInProgress) timeBadge = { label: '▶ En cours', class: 'status-badge badge-warning' };
                else if (isLocked) timeBadge = { label: '🔒 Verrouillée', class: 'status-badge badge-info' };
                else if (daysDiff !== null) {
                    if (daysDiff < 0) timeBadge = { label: 'En retard ⚠️', class: 'status-badge badge-error' };
                    else if (daysDiff === 0) timeBadge = { label: "Aujourd'hui ⚡", class: 'status-badge badge-warning' };
                    else timeBadge = { label: 'Planifiée', class: 'status-badge badge-info' };
                }

                let canLock = false;
                if (isEditable && seanceDate) {
                    const nowMs = new Date().getTime();
                    const msToStart = seanceDate.getTime() - nowMs;
                    if (typeName.includes('ouverture') && msToStart <= (15 * 60 * 1000)) canLock = true;
                }

                let hasMenuActions = false;
                if (isEditable) hasMenuActions = true; 
                if (isLocked) hasMenuActions = true;   

                return {
                    ...c,
                    headerClass: isTech ? 'card-header card-header-tech' : isFin ? 'card-header card-header-fin' : isAdj ? 'card-header card-header-adj' : 'card-header card-header-neutral',
                    typeLabel: c.recordTypeName,
                    formattedDate: this.formatDisplayDate(c.dateSeance), 
                    memberCount: c.memberCount || 0,
                    timeBadge: timeBadge,
                    showBadge: true,
                    isFinished: isFinished,
                    isEditable: isEditable,
                    isLocked: isLocked,
                    isInProgress: isInProgress,
                    canLock: canLock,
                    showMenu: hasMenuActions,
                    menuConfigureValue: `configure:${c.Id}`,
                    menuEditValue: `edit:${c.Id}`,
                    menuDeleteValue: `delete:${c.Id}`,
                    menuResendExpiredValue: `resendExpired:${c.Id}`,
                    sequenceOrder: c.sequenceOrder || 99
                };
            }).sort((a, b) => a.sequenceOrder - b.sequenceOrder);
            
            this.isLoading = false;
        } catch (e) {
            console.error(e);
            if (!isBackground) this.showToast('Erreur', e?.body?.message || e.message, 'error');
            this.isLoading = false;
        }
    }

    // --- HELPERS (Same as before) ---
    loadRolePicklist() {
         getPicklistValues({ objectName: 'Membre_Commission__c', fieldName: 'Role__c' })
        .then(result => { if (result) this.availableRoles = result.map(r => r.value).join(','); })
        .catch(err => console.error(err));
    }
    
    getNextPhase(current) {
        if (!current) return 'Ouverture Technique';
        const map = {
            'Ouverture Technique': 'Dépouillement Technique',
            'Dépouillement Technique': 'Ouverture Financière',
            'Ouverture Financière': 'Dépouillement Financier',
            'Dépouillement Financier': 'Adjudication'
        };
        return map[current] || null;
    }

    formatDisplayDate(dateVal) {
        if (!dateVal) return 'Date non définie';
        return new Date(dateVal).toLocaleString('fr-FR', {
            day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit'
        });
    }

    handleNameClick(e) {
        const id = e.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: id, objectApiName: 'Commission_Ouverture__c', actionName: 'view' }
        });
    }

    async handleLockClick(e) {
        const comiteId = e.currentTarget.dataset.id;
        const comite = this.comites.find(c => c.Id === comiteId);
        if (comite && (!comite.memberCount || comite.memberCount === 0)) {
            this.showToast('Attention', 'Impossible de verrouiller : aucun membre assigné.', 'warning');
            return;
        }
        if (!confirm("Voulez-vous verrouiller la séance et envoyer les clés ?")) return;
        this.isLoading = true;
        try {
            await lockSession({ comiteId: comiteId });
            this.showToast('Succès', 'Séance verrouillée !', 'success');
            getRecordNotifyChange([{recordId: this._recordId}]);
            await this.loadComites(false);
        } catch (err) {
            this.showToast('Erreur', err?.body?.message || err.message, 'error');
        } finally { this.isLoading = false; }
    }
    
    handleMenuSelect(event) {
        const [action, comiteId] = event.detail.value.split(':');
        if (action === 'configure') this.openMembersModal(comiteId);
        else if (action === 'edit') this.openEditModalById(comiteId);
        else if (action === 'delete') this.openDeleteModalById(comiteId);
        else if (action === 'resendExpired') this.handleResendExpired(comiteId);
    }

    closeModal() { this.showCreateModal = false; this.showEditModal = false; }
    cancelMembers() { this.showMembersModal = false; }
    handleComiteRecordTypeChange(e) { this.selectedComiteRecordType = e.detail.value; }
    handleComiteDateChange(e) { this.comiteDate = e.target.value; }
    handleComiteTimeChange(e) { this.comiteTime = e.target.value; }
    
    openEditModalById(comiteId) {
        const comite = this.comites.find(c => c.Id === comiteId);
        if (!comite) return;
        this.editComiteId = comiteId;
        this.editComiteName = comite.Name;
        this.selectedComiteRecordType = comite.recordTypeName; 
        if (comite.dateSeance) {
            try {
                const dt = new Date(comite.dateSeance);
                const pad = (n) => n.toString().padStart(2, '0');
                const yyyy = dt.getFullYear();
                const mm = pad(dt.getMonth() + 1);
                const dd = pad(dt.getDate());
                this.comiteDate = `${yyyy}-${mm}-${dd}`;
                const hh = pad(dt.getHours());
                const min = pad(dt.getMinutes());
                this.comiteTime = `${hh}:${min}`;
            } catch (e) { console.error(e); }
        }
        this.showEditModal = true;
        this.showCreateModal = false;
    }

    async openDeleteModalById(comiteId) {
        const comite = this.comites.find(c => c.Id === comiteId);
        if (!comite) return;
        if (!confirm(`Voulez-vous vraiment supprimer la séance "${comite.Name}" ?`)) return;
        this.isLoading = true;
        try {
            await deleteComite({ comiteId: comiteId });
            this.showToast('Succès', 'Séance supprimée', 'success');
            await this.loadComites(false);
        } catch (err) {
            this.showToast('Erreur', err?.body?.message || err.message, 'error');
        } finally { this.isLoading = false; }
    }
    
    async handleSaveComite() {
        if (!this.selectedComiteRecordType || !this.comiteDate) {
            this.showToast('Attention', 'Veuillez remplir tous les champs obligatoires', 'warning');
            return;
        }
        const dateTime = this.combineDateTime(this.comiteDate, this.comiteTime);
        this.isLoading = true;
        try {
            if (this.showEditModal && this.editComiteId) {
                await updateComiteDate({ comiteId: this.editComiteId, newDate: dateTime });
                this.showToast('Succès', 'Séance modifiée', 'success');
            } else {
                await createComite({ appelOffresId: this._recordId, recordTypeName: this.selectedComiteRecordType, dateSeance: dateTime });
                this.showToast('Succès', 'Séance planifiée', 'success');
                getRecordNotifyChange([{recordId: this._recordId}]);
            }
            this.closeModal();
            await this.loadComites(false);
        } catch (err) {
            this.showToast('Erreur', err?.body?.message || err.message, 'error');
        } finally { this.isLoading = false; }
    }
    
    handleAdvancePhaseClick() {
        if (this.isAdvancingPhase) return;
        this.isAdvancingPhase = true;
        this.isLoading = true;
        advanceAoPhaseIfAllClosed({ appelOffresId: this._recordId })
        .then(next => {
            this.aoPhase = next;
            this.showAdvancePhaseButton = false; 
            this.showToast('Succès', `Phase du comité mise à jour: ${next}`, 'success');
            getRecordNotifyChange([{recordId: this._recordId}]);
            return this.loadComites(false); 
        })
        .catch(err => {
            this.showToast('Attention', err?.body?.message || err.message, 'warning');
            this.loadComites(true); 
        })
        .finally(() => {
            this.isLoading = false;
            this.isAdvancingPhase = false;
        });
    }

    handleResendExpired(comiteId) {
        this.isLoading = true;
        resendExpiredCodes({ comiteId: comiteId })
        .then(count => {
            if (count > 0) this.showToast('Succès', `${count} nouveau(x) code(s) envoyé(s) !`, 'success');
            else this.showToast('Info', 'Aucun code expiré trouvé.', 'info');
        })
        .catch(err => this.showToast('Erreur', err?.body?.message || err.message, 'error'))
        .finally(() => this.isLoading = false);
    }

    showToast(t, m, v) { this.dispatchEvent(new ShowToastEvent({ title: t, message: m, variant: v })); }
    
    get comiteCount() { return this.comites.length; }
    get hasComites() { return this.comites.length > 0; }
    get isEditOrCreateModalOpen() { return this.showCreateModal || this.showEditModal; }
    get modalTitle() { return this.showEditModal ? `Modifier Séance: ${this.editComiteName}` : 'Planifier une Nouvelle Séance'; }
    
    get comiteRecordTypeOptions() {
        const defaults = ['Ouverture des plis techniques', 'Comité technique', 'Ouverture des plis financiers','Comité financier','Adjudication'];
        const list = this.availableComiteRecordTypes ? this.availableComiteRecordTypes.split(',') : defaults;
        return list.map(s => ({ label: s.trim(), value: s.trim() }));
    }

    get memberRoleOptions() {
        const list = this.availableRoles ? this.availableRoles.split(',') : [];
        return list.map(s => ({ label: s.trim(), value: s.trim() }));
    }

    get showKeyHolderToggle() { return this.isOuvertureSession; }

    toggleCreateForm() {
        this.showCreateModal = true;
        this.showEditModal = false;
        this.selectedComiteRecordType = null;
        this.comiteDate = null;
        this.comiteTime = null;
        this.editComiteId = null;
        this.editComiteName = null;
    }

    combineDateTime(d, t) { 
        if (!d) return null; 
        const [y, mo, da] = d.split('-').map(Number); 
        const [h, mi] = (t || '00:00').split(':').map(Number); 
        const dt = new Date(y, mo - 1, da, h, mi);
        return dt.toISOString(); 
    }
}