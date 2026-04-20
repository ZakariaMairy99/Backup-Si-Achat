import { LightningElement, api, track } from 'lwc';
import getSummary from '@salesforce/apex/SoumissionSummaryController.getSummary';
import getOrCreateConversation from '@salesforce/apex/MessageController.getOrCreateConversation';
import getUnreadForSoumissions from '@salesforce/apex/MessageController.getUnreadForSoumissions';
import getSuppliers from '@salesforce/apex/SoumissionSummaryController.getSuppliers';
import resolveAppelOffresId from '@salesforce/apex/SoumissionSummaryController.resolveAppelOffresId';
import updateCommitteeDecision from '@salesforce/apex/SoumissionSummaryController.updateCommitteeDecision';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class SoumissionSummary extends LightningElement {
    @api recordId;
    @api objectApiName;
    _appelOffresId = null;
    @track _suppliers = [];
    @track supplierUnreadMap = {};
    @track folderGroups = [];
    @api soumissionId;
    @track isModalOpen = false;
    @track selectedSupplier = null;
    @track isLoading = false;
    @track error;
    @track currentConversationId = null;
    @track activeTab = 'technique';
    @track supplierMetricsMap = {};

    // Liste
    @track searchTerm = '';
    @track filterStatus = 'all';
    @track filterFiles = 'all';
    @track filterDate = 'all';
    @track sortBy = 'date_desc';
    @track viewMode = 'cards';
    @track suppliersCurrentPage = 1;

    // Modal / documents
    @track decisionLoading = false;
    @track docFilter = 'all';
    @track docSort = 'default';
    @track selectedPreviewItem = null;
    @track docVisibleLimit = 20;
    @track isDecisionConfirmOpen = false;
    @track pendingDecision = null;

    connectedCallback() { this.initData().then(() => this.startUnreadPolling()); }
    disconnectedCallback() { this.stopUnreadPolling(); }

    get formattedSuppliers() {
        return this._suppliers.map(s => {
            const base = { ...s };
            const metrics = this.supplierMetricsMap[base.soumissionId] || {};
            const serverTechnique = !!base.canViewTechnique;
            const serverFinancier = !!base.canViewFinancier;
            const rname = (base.recordTypeName || this.getRecordTypeNameFromSupplier(base) || '').toLowerCase();
            const isComite = rname.includes('comit') || rname.includes('comité');
            let committeeTechnique = false, committeeFinancier = false;
            if (isComite) {
                const isTech = rname.includes('tech') || rname.includes('technique');
                const isFin  = rname.includes('fin')  || rname.includes('finance') || rname.includes('financier');
                if (isTech) committeeTechnique = true;
                if (isFin)  committeeFinancier = true;
                if (!isTech && !isFin) { committeeTechnique = true; committeeFinancier = true; }
            }

            const providedDocs = metrics.providedDocs || 0;
            const totalDocs = metrics.totalDocs || 0;
            const missingDocs = Math.max(0, totalDocs - providedDocs);
            const completeness = totalDocs > 0 ? Math.round((providedDocs / totalDocs) * 100) : 0;

            let cardStatusKey = 'critical';
            let cardStatusLabel = 'Critique';
            if (missingDocs === 0 && totalDocs > 0) {
                cardStatusKey = 'complete';
                cardStatusLabel = 'Complet';
            } else if (providedDocs > 0) {
                cardStatusKey = 'partial';
                cardStatusLabel = 'Incomplet';
            }

            const decision = base.decisionComite || 'En attente';
            const unreadCount = base.unread ? 1 : 0;
            let riskLevelKey = 'medium';
            let riskLevelLabel = 'Modéré';
            if (decision === 'Eliminé' || cardStatusKey === 'critical') {
                riskLevelKey = 'high';
                riskLevelLabel = 'Élevé';
            } else if (decision === 'Qualifié' && cardStatusKey === 'complete') {
                riskLevelKey = 'low';
                riskLevelLabel = 'Faible';
            }
            return {
                ...base,
                formattedDate:       this.formatDate(base.submissionDate),
                canViewTechnique:    serverTechnique || committeeTechnique,
                canViewFinancier:    serverFinancier || committeeFinancier,
                canViewAutres:       true,
                canViewAdministratif:true,
                providedDocs,
                totalDocs,
                missingDocs,
                completeness,
                score: metrics.score || 0,
                hasFiles: providedDocs > 0,
                cardStatusKey,
                cardStatusLabel,
                statusBadgeClass: `status-pill ${cardStatusKey}`,
                cardClassName: `folder-card-modern ${cardStatusKey}`,
                decision,
                decisionClass: `decision-pill ${decision === 'Qualifié' ? 'qualified' : (decision === 'Eliminé' ? 'eliminated' : 'pending')}`,
                riskLevelKey,
                riskLevelLabel,
                riskClass: `risk-pill ${riskLevelKey}`,
                messagesCount: unreadCount,
                latestActivityLabel: base.submissionDate ? this.formatDate(base.submissionDate) : 'N/A'
            };
        });
    }

    get suppliers() { return this.formattedSuppliers; }
    formatDate(d) { if (!d) return ''; try { return new Date(d).toLocaleDateString(); } catch (e) { return d; } }
    get hasFolderGroups()  { return this.folderGroups && this.folderGroups.length > 0; }
    get hasAnyFile() {
        try { return (this.folderGroups || []).some(g => (g.items || []).some(it => !!it.showExt)); } catch (e) { return false; }
    }

    get folderGroupsFiltered() {
        const tech = [], fin = [], other = [], admin = [];
        (this.folderGroups || []).forEach(g => {
            const key = (g.name || '').toLowerCase();
            if      (key.includes('tech'))                              tech.push(g);
            else if (key.includes('financ') || key.includes('finance'))  fin.push(g);
            else if (key.includes('admin'))                             admin.push(g);
            else                                                        other.push(g);
        });
        return { technique: tech, financier: fin, administratif: admin, autres: other };
    }

    get techniqueGroups()     { return (this.folderGroupsFiltered && this.folderGroupsFiltered.technique)    || []; }
    get financierGroups()     { return (this.folderGroupsFiltered && this.folderGroupsFiltered.financier)    || []; }
    get autresGroups()        { return (this.folderGroupsFiltered && this.folderGroupsFiltered.autres)       || []; }
    get administratifGroups() { return (this.folderGroupsFiltered && this.folderGroupsFiltered.administratif)|| []; }

    get statusFilterOptions() {
        return [
            { label: 'Tous statuts', value: 'all' },
            { label: 'Complet', value: 'complete' },
            { label: 'Incomplet', value: 'partial' },
            { label: 'Critique', value: 'critical' },
            { label: 'Qualifié', value: 'qualified' },
            { label: 'Eliminé', value: 'eliminated' }
        ];
    }

    get filesFilterOptions() {
        return [
            { label: 'Tous', value: 'all' },
            { label: 'Avec fichiers', value: 'with' },
            { label: 'Sans fichiers', value: 'without' }
        ];
    }

    get dateFilterOptions() {
        return [
            { label: 'Toutes dates', value: 'all' },
            { label: '7 derniers jours', value: 'recent' },
            { label: 'Plus anciennes', value: 'older' }
        ];
    }

    get sortOptions() {
        return [
            { label: 'Date (récent)', value: 'date_desc' },
            { label: 'Date (ancien)', value: 'date_asc' },
            { label: 'Complétude', value: 'completion_desc' },
            { label: 'Score', value: 'score_desc' },
            { label: 'Nom A-Z', value: 'name_asc' }
        ];
    }

    get docFilterOptions() {
        return [
            { label: 'Tous', value: 'all' },
            { label: 'Fournis', value: 'provided' },
            { label: 'Manquants', value: 'missing' }
        ];
    }

    get docSortOptions() {
        return [
            { label: 'Ordre dossier', value: 'default' },
            { label: 'Nom', value: 'name' },
            { label: 'Type', value: 'type' },
            { label: 'Statut', value: 'status' }
        ];
    }

    get suppliersForDisplay() {
        const search = (this.searchTerm || '').trim().toLowerCase();
        const now = Date.now();
        const sevenDays = 7 * 24 * 60 * 60 * 1000;

        let list = (this.suppliers || []).filter(s => {
            if (search && !(s.accountName || '').toLowerCase().includes(search)) return false;

            if (this.filterStatus === 'complete' && s.cardStatusKey !== 'complete') return false;
            if (this.filterStatus === 'partial' && s.cardStatusKey !== 'partial') return false;
            if (this.filterStatus === 'critical' && s.cardStatusKey !== 'critical') return false;
            if (this.filterStatus === 'qualified' && s.decision !== 'Qualifié') return false;
            if (this.filterStatus === 'eliminated' && s.decision !== 'Eliminé') return false;

            if (this.filterFiles === 'with' && !s.hasFiles) return false;
            if (this.filterFiles === 'without' && s.hasFiles) return false;

            if (this.filterDate !== 'all') {
                const d = s.submissionDate ? new Date(s.submissionDate).getTime() : null;
                if (!d) return false;
                const isRecent = (now - d) <= sevenDays;
                if (this.filterDate === 'recent' && !isRecent) return false;
                if (this.filterDate === 'older' && isRecent) return false;
            }
            return true;
        });

        list = [...list].sort((a, b) => {
            if (this.sortBy === 'date_asc') return new Date(a.submissionDate || 0) - new Date(b.submissionDate || 0);
            if (this.sortBy === 'completion_desc') return (b.completeness || 0) - (a.completeness || 0);
            if (this.sortBy === 'score_desc') return (b.score || 0) - (a.score || 0);
            if (this.sortBy === 'name_asc') return (a.accountName || '').localeCompare(b.accountName || '', 'fr');
            return new Date(b.submissionDate || 0) - new Date(a.submissionDate || 0);
        });

        return list;
    }

    get suppliersCountLabel() {
        return `${this.suppliersForDisplay.length} fournisseur(s)`;
    }

    get isCardsView() { return this.viewMode === 'cards'; }
    get isTableView() { return this.viewMode === 'table'; }
    get cardsToggleClass() { return `view-toggle${this.isCardsView ? ' active' : ''}`; }
    get tableToggleClass() { return `view-toggle${this.isTableView ? ' active' : ''}`; }

    get suppliersPageSize() {
        return this.isTableView ? 20 : 12;
    }

    get suppliersTotalPages() {
        const total = this.suppliersForDisplay.length;
        return Math.max(1, Math.ceil(total / this.suppliersPageSize));
    }

    get suppliersCurrentPageSafe() {
        return Math.min(Math.max(1, this.suppliersCurrentPage), this.suppliersTotalPages);
    }

    get suppliersDisplayStart() {
        if (!this.suppliersForDisplay.length) return 0;
        return (this.suppliersCurrentPageSafe - 1) * this.suppliersPageSize + 1;
    }

    get suppliersDisplayEnd() {
        if (!this.suppliersForDisplay.length) return 0;
        return Math.min(this.suppliersDisplayStart + this.pagedSuppliersForDisplay.length - 1, this.suppliersForDisplay.length);
    }

    get suppliersDisplayRangeLabel() {
        if (!this.suppliersForDisplay.length) return 'Affichage 0 / 0';
        return `Affichage ${this.suppliersDisplayStart}-${this.suppliersDisplayEnd} / ${this.suppliersForDisplay.length}`;
    }

    get shouldShowSupplierPagination() {
        return this.suppliersForDisplay.length > this.suppliersPageSize;
    }

    get isSuppliersPrevDisabled() {
        return this.suppliersCurrentPage <= 1;
    }

    get isSuppliersNextDisabled() {
        return this.suppliersCurrentPage >= this.suppliersTotalPages;
    }

    get pagedSuppliersForDisplay() {
        const safePage = this.suppliersCurrentPageSafe;
        const start = (safePage - 1) * this.suppliersPageSize;
        const end = start + this.suppliersPageSize;
        return this.suppliersForDisplay.slice(start, end);
    }

    handleSuppliersPrevPage() {
        if (this.isSuppliersPrevDisabled) return;
        this.suppliersCurrentPage -= 1;
    }

    handleSuppliersNextPage() {
        if (this.isSuppliersNextDisabled) return;
        this.suppliersCurrentPage += 1;
    }

    resetSuppliersPagination() {
        this.suppliersCurrentPage = 1;
    }

    isPreviewableExtension(ext) {
        const normalized = (ext || '').toLowerCase();
        return normalized.includes('pdf') || ['png', 'jpg', 'jpeg', 'gif', 'bmp', 'webp'].includes(normalized);
    }

    get hasSelectedPreview() {
        return !!this.selectedPreviewItem;
    }

    get selectedPreviewUrl() {
        return this.selectedPreviewItem?.url || '';
    }

    get selectedPreviewLabel() {
        return this.selectedPreviewItem?.name || this.selectedPreviewItem?.fileTitle || 'Aperçu document';
    }

    get selectedPreviewSubtitle() {
        if (!this.selectedPreviewItem) return '';
        const parts = [];
        if (this.selectedPreviewItem.displayType) parts.push(this.selectedPreviewItem.displayType);
        if (this.selectedPreviewItem.availabilityLabel) parts.push(this.selectedPreviewItem.availabilityLabel);
        if (this.selectedPreviewItem.date) parts.push(`Mis à jour le ${this.selectedPreviewItem.date}`);
        return parts.join(' • ');
    }

    get isSelectedPreviewPdf() {
        return !!this.selectedPreviewItem && (this.selectedPreviewItem.fileExt || '').toLowerCase().includes('pdf');
    }

    get isSelectedPreviewImage() {
        const ext = (this.selectedPreviewItem?.fileExt || '').toLowerCase();
        return !!this.selectedPreviewItem && ['png', 'jpg', 'jpeg', 'gif', 'bmp', 'webp'].includes(ext);
    }

    get isSelectedPreviewRenderable() {
        return this.isSelectedPreviewPdf || this.isSelectedPreviewImage;
    }

    get activeFolderItems() {
        let groups = [];
        if      (this.activeTab === 'technique')     groups = this.techniqueGroups;
        else if (this.activeTab === 'financier')     groups = this.financierGroups;
        else if (this.activeTab === 'administratif') groups = this.administratifGroups;
        else if (this.activeTab === 'autres')        groups = this.autresGroups;
        else return [];

        const items = [];
        groups.forEach(g => {
            (g.items || []).forEach((it, idx) => {
                const inputType  = (it.inputType || '').toLowerCase();
                const isFileType = inputType === 'file';
                const isStr      = inputType === 'string' || inputType === 'text';
                const ext        = isFileType ? this.extractExt(it.fileType || it.value || '') : '';

                // Propager les sous-champs issus de l'Apex
                const hasSubFields    = isStr && !!(it.hasSubFields);
                const subFieldAnswers = hasSubFields ? (it.subFieldAnswers || []).map((sf, sfIdx) => ({
                    ...sf,
                    sfKey: `sf-${idx}-${sfIdx}` // clé unique pour for:each
                })) : [];

                items.push({
                    ...it,
                    itemKey: `${g.name || 'general'}-${idx}-${it.name || 'item'}`,
                    index:         String(idx + 1),
                    ext,
                    showExt:       isFileType,
                    displayType:   isFileType ? ext : (inputType === 'checkbox' ? 'Checkbox' : (isStr ? 'String' : inputType || 'N/A')),
                    isCheckbox:    inputType === 'checkbox',
                    isString:      isStr,
                    hasSubFields,
                    subFieldAnswers,
                    displayAnswer: this.computeDisplayAnswer(it),
                    comment:       it.comment || '',
                    date:          it.submissionDate || '',
                    url:           it.downloadUrl || it.url || it.value || '#',
                    isRequired:    it.isRequired !== false,
                    availabilityLabel: isFileType ? (it.provided ? 'Fourni' : 'Manquant') : (it.provided ? 'Renseigné' : 'Manquant'),
                    availabilityClass: it.provided ? 'doc-availability ok' : 'doc-availability missing'
                });
            });
        });
        return items;
    }

    get filteredActiveFolderItems() {
        let items = [...this.activeFolderItems];

        if (this.docFilter === 'provided') items = items.filter(i => !!i.provided);
        if (this.docFilter === 'missing') items = items.filter(i => !i.provided);

        if (this.docSort === 'name') items.sort((a, b) => (a.name || '').localeCompare(b.name || '', 'fr'));
        if (this.docSort === 'type') items.sort((a, b) => (a.displayType || '').localeCompare(b.displayType || '', 'fr'));
        if (this.docSort === 'status') items.sort((a, b) => Number(!!b.provided) - Number(!!a.provided));

        return items;
    }

    get groupedActiveFolderItems() {
        const required = this.filteredActiveFolderItems.filter(i => i.isRequired !== false);
        const optional = this.filteredActiveFolderItems.filter(i => i.isRequired === false);
        const groups = [];
        if (required.length) groups.push({ key: 'required', label: 'Obligatoires', items: required });
        if (optional.length) groups.push({ key: 'optional', label: 'Optionnels', items: optional });
        return groups;
    }

    get groupedActiveFolderItemsLimited() {
        const groups = this.groupedActiveFolderItems;
        let remaining = this.docVisibleLimit;
        const limited = [];

        for (const g of groups) {
            if (remaining <= 0) break;
            const slice = (g.items || []).slice(0, remaining);
            if (slice.length) {
                limited.push({ ...g, items: slice });
                remaining -= slice.length;
            }
        }

        return limited;
    }

    get documentsTotalCount() {
        return this.filteredActiveFolderItems.length;
    }

    get documentsVisibleCount() {
        return this.groupedActiveFolderItemsLimited.reduce((sum, g) => sum + (g.items || []).length, 0);
    }

    get canShowMoreDocuments() {
        return this.documentsVisibleCount < this.documentsTotalCount;
    }

    get documentsVisibleCountLabel() {
        return `${this.documentsVisibleCount} / ${this.documentsTotalCount} documents affichés`;
    }

    handleShowMoreDocuments() {
        this.docVisibleLimit += 20;
    }

    get hasGroupedItems() {
        return this.groupedActiveFolderItems.length > 0;
    }

    get activeSupplierSummary() {
        return (this.suppliers || []).find(s => s.soumissionId === this.soumissionId) || {
            providedDocs: 0,
            totalDocs: 0,
            messagesCount: 0,
            latestActivityLabel: 'N/A',
            decision: 'En attente',
            statusBadgeClass: 'status-pill partial',
            cardStatusKey: 'partial'
        };
    }

    get modalStatusLabel() {
        const s = this.activeSupplierSummary;
        if (!s) return 'En cours d\'analyse';
        if (s.decision === 'Qualifié') return 'Qualifié';
        if (s.decision === 'Eliminé') return 'Eliminé';
        if (s.cardStatusKey === 'complete') return 'Prêt pour décision';
        if (s.cardStatusKey === 'partial') return 'En cours d\'analyse';
        return 'Critique - incomplet';
    }

    get modalStatusClass() {
        const s = this.activeSupplierSummary;
        if (!s) return 'status-pill partial';
        if (s.decision === 'Qualifié') return 'status-pill complete';
        if (s.decision === 'Eliminé') return 'status-pill critical';
        return s.statusBadgeClass;
    }

    get showDecisionActions() {
        const decision = this.activeSupplierSummary?.decision;
        return decision !== 'Qualifié' && decision !== 'Eliminé';
    }

    get techniqueCount() { return this.countItems(this.techniqueGroups); }
    get financierCount() { return this.countItems(this.financierGroups); }
    get administratifCount() { return this.countItems(this.administratifGroups); }
    get autresCount() { return this.countItems(this.autresGroups); }

    get techniqueTabLabel() { return 'Dossier technique'; }
    get financierTabLabel() { return 'Dossier financier'; }
    get administratifTabLabel() { return 'Dossier administratif'; }
    get autresTabLabel() { return 'Dossier complémentaire'; }

    get decisionConfirmTitle() {
        return this.pendingDecision === 'Qualifié' ? 'Confirmer la qualification' : 'Confirmer l\'élimination';
    }

    get decisionConfirmMessage() {
        if (this.pendingDecision === 'Qualifié') {
            return 'Voulez-vous valider ce fournisseur comme qualifié ?';
        }
        return 'Voulez-vous rejeter ce fournisseur et marquer sa soumission comme éliminée ?';
    }

    closeModal()       { this.isModalOpen = false; }
    overlayClick(evt)  { if (evt.target === evt.currentTarget) this.isModalOpen = false; }
    extractExt(str)    { if (!str) return 'doc'; const match = str.match(/\.(\w+)$/); return match ? match[1] : 'doc'; }

    async syncConversationPanel() {
        try {
            const convId = this.soumissionId ? await getOrCreateConversation({ soumissionId: this.soumissionId }) : null;
            this.currentConversationId = convId;
            await new Promise(r => requestAnimationFrame(r));
            const msgComp = this.template.querySelector('c-soumission-messages');
            if (msgComp && convId) {
                if (typeof msgComp.setConversationId === 'function') msgComp.setConversationId(convId);
                else msgComp.conversationId = convId;
            }
        } catch (e) {}
    }

    async initData() {
        if (!this.recordId) return;
        this.isLoading = true; this.error = null;
        try {
            let appelId = this.recordId;
            try {
                if (this.objectApiName && String(this.objectApiName).toLowerCase() === 'commission_ouverture__c') {
                    const resolved = await resolveAppelOffresId({ recordId: this.recordId });
                    if (resolved) appelId = resolved;
                }
            } catch (err) {}
            this._appelOffresId = appelId;
            const list = await getSuppliers({ appelOffresId: appelId });
            this._suppliers = (list || []).map(s => ({ ...s }));
            await this.buildSupplierMetrics(appelId, this._suppliers);
            const first = (this._suppliers || []).find(s => s && s.soumissionId);
            if (first) { this.soumissionId = first.soumissionId; await this.loadSummary(); }
        } catch (e) {
            this.error = 'Erreur lors du chargement des fournisseurs: ' + (e?.body?.message || e.message);
        } finally {
            this.isLoading = false;
            try { this.refreshUnreadStates(); } catch (e) {}
        }
    }

    startUnreadPolling() {
        if (this._pollInterval) return;
        this.refreshUnreadStates();
        this._pollInterval = setInterval(() => this.refreshUnreadStates(), 30000);
    }

    stopUnreadPolling() { if (this._pollInterval) { clearInterval(this._pollInterval); this._pollInterval = null; } }

    async refreshUnreadStates() {
        try {
            const soumIds = (this._suppliers || []).map(s => s.soumissionId).filter(id => !!id);
            if (!soumIds || soumIds.length === 0) return;
            const mapRes = await getUnreadForSoumissions({ soumissionIds: soumIds });
            this.supplierUnreadMap = { ...this.supplierUnreadMap };
            for (const k of Object.keys(mapRes || {})) this.supplierUnreadMap[k] = !!mapRes[k];
            this._suppliers = (this._suppliers || []).map(s => ({ ...s, unread: !!this.supplierUnreadMap[s.soumissionId] }));
        } catch (e) {}
    }

    async loadSummary() {
        if (!this.soumissionId) return;
        this.isLoading = true; this.error = null;
        try {
            const appelId = this._appelOffresId || this.recordId;
            const dto = await getSummary({ appelOffresId: appelId, soumissionId: this.soumissionId });
            const processedItems = (dto?.items || []).map(it => {
                const isFile    = (it.inputType || '').toLowerCase() === 'file';
                const provided  = !!it.provided;
                const iconName  = this.resolveIconName(it);
                const ext       = (it.contentExtension || (it.fileType ? this.extractExt(it.fileType) : '')) || '';
                const actionType = isFile && this.isPreviewableExtension(ext) ? 'preview' : (isFile ? 'download' : 'action');
                return {
                    ...it,
                    isFile,
                    provided,
                    isPreview:         actionType === 'preview',
                    isDownload:        actionType === 'download',
                    cssClass:          provided ? 'item provided' : 'item missing',
                    displayValue:      it.value || 'N/A',
                    iconName,
                    url:               it.downloadUrl || it.url || it.value || '#',
                    fileExt:           ext,
                    actionType,
                    fileTitle:         it.title || it.name || '',
                    downloadVersionId: it.downloadVersionId || null,
                    displayAnswer:     this.computeDisplayAnswer(it),
                    isRequired:        it.isRequired !== false
                };
            });
            this.folderGroups = this.groupByFolder(processedItems);
            this._suppliers   = (this._suppliers || []).map(s => ({ ...s, unread: !!this.supplierUnreadMap[s.soumissionId] }));
            this.selectedPreviewItem = null;
            this.docVisibleLimit = 20;
        } catch (e) {
            this.error = 'Erreur lors du chargement du récapitulatif: ' + (e?.body?.message || e.message);
            this.folderGroups = [];
        } finally { this.isLoading = false; }
    }

    resolveIconName(item) {
        const input = (item.inputType || '').toLowerCase();
        const ft    = (item.fileType   || '').toLowerCase();
        if (input === 'checkbox') return 'utility:check';
        if (input === 'string' || input === 'text') return 'utility:text';
        if (ft.includes('.pdf')  || ft === '.pdf')  return 'doctype:pdf';
        if (ft.includes('.xls')  || ft.includes('excel') || ft === '.xlsx' || ft === '.xls') return 'doctype:excel';
        if (ft.includes('.csv'))  return 'doctype:csv';
        return 'standard:document';
    }

    get headerTitle() {
        const name = (this.selectedSupplier && this.selectedSupplier.accountName) || '';
        let tabLabel = '';
        if      (this.isTabTechnique)     tabLabel = 'Dossier technique';
        else if (this.isTabFinancier)     tabLabel = 'Dossier financier';
        else if (this.isTabAdministratif) tabLabel = 'Dossier administratif';
        else if (this.isTabAutres)        tabLabel = 'Dossier complémentaire';
        else                              tabLabel = 'Dossiers';
        let idx = '';
        try { const pos = (this._suppliers || []).findIndex(s => s && s.soumissionId === this.soumissionId); if (pos >= 0) idx = String(pos + 1) + '. '; } catch (e) {}
        return `${idx}${tabLabel}` + (name ? ` - ${name}` : '');
    }

    getRecordTypeNameFromSupplier(supplier) {
        if (!supplier) return null;
        for (const key of Object.keys(supplier)) {
            if (String(key).toLowerCase().includes('recordtype') && supplier[key]) {
                const val = supplier[key];
                if (typeof val === 'string') return val;
                if (val && typeof val === 'object' && val.Name) return val.Name;
            }
        }
        return null;
    }

    getTousFlagFromSupplier(supplier) {
        if (!supplier) return false;
        if (supplier.Tous_Membres_Deverrouilles__c !== undefined) return !!supplier.Tous_Membres_Deverrouilles__c;
        for (const key of Object.keys(supplier)) {
            const lk = key.toLowerCase();
            if (lk.includes('tous') && lk.includes('deverrou')) return !!supplier[key];
        }
        return false;
    }

    getStageIndex(recordTypeName) {
        if (!recordTypeName) return -1;
        const order = ['ouverture des plis techniques','dépouillement tech','ouverture financière','ouverture des plis financiers','dépouillement fin','adjudication','termin'];
        const name = recordTypeName.toLowerCase();
        for (let i = 0; i < order.length; i++) { if (name.includes(order[i])) return i; }
        return -1;
    }

    groupByFolder(items) {
        const map = items.reduce((acc, it) => {
            const key = it.folder || 'Général';
            if (!acc[key]) acc[key] = [];
            acc[key].push(it);
            return acc;
        }, {});
        return Object.keys(map).map(name => ({ name, items: map[name] }));
    }

    get isTabTechnique()     { return this.activeTab === 'technique'; }
    get isTabFinancier()     { return this.activeTab === 'financier'; }
    get isTabAutres()        { return this.activeTab === 'autres'; }
    get isTabAdministratif() { return this.activeTab === 'administratif'; }
    get isTabMessages()      { return this.activeTab === 'messages'; }

    tabClass(tab) { return this.activeTab === tab ? 'tab-btn active' : 'tab-btn'; }
    get messagesTabClass()      { return this.tabClass('messages'); }

    get selectedFormattedSupplier() {
        if (!this.soumissionId) return this.selectedSupplier;
        return (this.suppliers || []).find(s => s && s.soumissionId === this.soumissionId) || this.selectedSupplier || null;
    }

    get selectedSupplierFlags()    { return this.selectedFormattedSupplier || null; }
    get isTabLockedTechnique()     { const s = this.selectedSupplierFlags; return s ? !s.canViewTechnique : false; }
    get isTabLockedFinancier()     { const s = this.selectedSupplierFlags; return s ? !s.canViewFinancier : false; }
    get techniqueIcon()            { return this.isTabLockedTechnique ? 'utility:lock' : 'utility:check'; }
    get financierIcon()            { return this.isTabLockedFinancier ? 'utility:lock' : 'utility:check'; }
    get techniqueTabClass()        { return this.tabClass('technique') + (this.isTabLockedTechnique ? ' locked' : '') + ' ' + this.getTabHealthClass(this.techniqueGroups); }
    get financierTabClass()        { return this.tabClass('financier') + (this.isTabLockedFinancier ? ' locked' : '') + ' ' + this.getTabHealthClass(this.financierGroups); }
    get administratifTabClass()    { return this.tabClass('administratif') + ' ' + this.getTabHealthClass(this.administratifGroups); }
    get autresTabClass()           { return this.tabClass('autres') + ' ' + this.getTabHealthClass(this.autresGroups); }

    async handleTabClick(evt) {
        const t = evt.currentTarget.dataset.tab;
        if (!t) return;
        if (t === 'technique' && this.isTabLockedTechnique) return;
        if (t === 'financier' && this.isTabLockedFinancier) return;
        this.activeTab = t;
        this.docVisibleLimit = 20;
        if (t === 'messages') {
            await this.syncConversationPanel();
        }
    }

    handleSelectSupplier(evt) {
        const sid = evt.currentTarget.dataset.sid;
        if (!sid || sid === this.soumissionId) return;
        this.soumissionId = sid; this.loadSummary();
    }

    handleUnreadChange(evt) {
        try {
            const { unread } = evt.detail || {};
            if (this.soumissionId) {
                this.supplierUnreadMap = { ...this.supplierUnreadMap, [this.soumissionId]: !!unread };
                this._suppliers = (this._suppliers || []).map(s => ({ ...s, unread: !!this.supplierUnreadMap[s.soumissionId] }));
            }
        } catch (e) {}
    }

    async openModal(evt) {
        try {
            evt.preventDefault();
            const el  = evt.currentTarget || evt.target?.closest?.('[data-sid], [data-accountid]');
            const sid = el?.dataset?.sid;
            const aid = el?.dataset?.accountid;
            let supplier = null;
            if (sid) supplier = (this.suppliers || []).find(s => s.soumissionId === sid) || null;
            if (!supplier && aid) supplier = (this.suppliers || []).find(s => s.accountId === aid) || null;
            if (!supplier) supplier = { accountName: 'Fournisseur', formattedDate: '' };
            this.selectedSupplier = supplier;
            if (sid) { this.soumissionId = sid; await this.loadSummary(); }
            else     { this.soumissionId = null; this.folderGroups = []; }
            this.activeTab = 'messages';
            this.selectedPreviewItem = null;
            await this.syncConversationPanel();
            this.isModalOpen = true;
            await new Promise(r => requestAnimationFrame(r));
            const panel = this.template.querySelector('.modal-panel');
            if (panel) { panel.setAttribute('tabindex', '-1'); panel.focus(); }
        } catch (err) { this.isModalOpen = true; }
    }

    async openModalBySoumissionId(soumissionId, targetTab = 'messages') {
        if (!soumissionId) return;
        const supplier = (this.suppliers || []).find(s => s.soumissionId === soumissionId);
        this.selectedSupplier = supplier || null;
        this.soumissionId = soumissionId;
        await this.loadSummary();
        this.activeTab = targetTab;
        this.selectedPreviewItem = null;
        this.isModalOpen = true;
        await this.syncConversationPanel();
    }

    async buildSupplierMetrics(appelId, suppliers) {
        const metricsMap = {};
        const jobs = (suppliers || [])
            .filter(s => !!s.soumissionId)
            .map(async s => {
                try {
                    const dto = await getSummary({ appelOffresId: appelId, soumissionId: s.soumissionId });
                    const items = dto?.items || [];
                    const totalDocs = items.length;
                    const providedDocs = items.filter(it => !!it.provided).length;
                    const completeness = totalDocs > 0 ? Math.round((providedDocs / totalDocs) * 100) : 0;
                    const score = completeness;
                    metricsMap[s.soumissionId] = {
                        totalDocs,
                        providedDocs,
                        completeness,
                        score
                    };
                } catch (e) {
                    metricsMap[s.soumissionId] = { totalDocs: 0, providedDocs: 0, completeness: 0, score: 0 };
                }
            });

        await Promise.all(jobs);
        this.supplierMetricsMap = { ...metricsMap };
    }

    countItems(groups) {
        return (groups || []).reduce((sum, g) => sum + ((g.items || []).length), 0);
    }

    getTabHealthClass(groups) {
        const items = (groups || []).reduce((acc, g) => {
            (g.items || []).forEach(it => acc.push(it));
            return acc;
        }, []);
        if (!items.length) return 'tab-empty';
        const provided = items.filter(i => !!i.provided).length;
        if (provided === items.length) return 'tab-complete';
        if (provided > 0) return 'tab-partial';
        return 'tab-critical';
    }

    handleSearchChange(evt) { this.searchTerm = evt.target.value || ''; this.resetSuppliersPagination(); }
    handleFilterStatusChange(evt) { this.filterStatus = evt.detail.value; this.resetSuppliersPagination(); }
    handleFilterFilesChange(evt) { this.filterFiles = evt.detail.value; this.resetSuppliersPagination(); }
    handleFilterDateChange(evt) { this.filterDate = evt.detail.value; this.resetSuppliersPagination(); }
    handleSortChange(evt) { this.sortBy = evt.detail.value; this.resetSuppliersPagination(); }
    handleDocFilterChange(evt) { this.docFilter = evt.detail.value; this.docVisibleLimit = 20; }
    handleDocSortChange(evt) { this.docSort = evt.detail.value; this.docVisibleLimit = 20; }

    setCardsView() { this.viewMode = 'cards'; this.resetSuppliersPagination(); }
    setTableView() { this.viewMode = 'table'; this.resetSuppliersPagination(); }

    async handleQuickView(evt) {
        evt.stopPropagation();
        const sid = evt.currentTarget.dataset.sid;
        await this.openModalBySoumissionId(sid, 'administratif');
    }

    async handleQuickMessages(evt) {
        evt.stopPropagation();
        const sid = evt.currentTarget.dataset.sid;
        await this.openModalBySoumissionId(sid, 'messages');
    }

    handleCardKeyDown(evt) {
        if (evt.key === 'Enter' || evt.key === ' ') {
            evt.preventDefault();
            this.openModal(evt);
        }
    }

    get supplierIndex() {
        return (this.suppliersForDisplay || []).findIndex(s => s.soumissionId === this.soumissionId);
    }

    get hasPrevSupplier() {
        return this.supplierIndex > 0;
    }

    get hasNextSupplier() {
        const idx = this.supplierIndex;
        return idx >= 0 && idx < (this.suppliersForDisplay || []).length - 1;
    }

    get isPrevDisabled() {
        return !this.hasPrevSupplier;
    }

    get isNextDisabled() {
        return !this.hasNextSupplier;
    }

    async handlePrevSupplier() {
        if (!this.hasPrevSupplier) return;
        const prev = this.suppliersForDisplay[this.supplierIndex - 1];
        if (prev?.soumissionId) {
            await this.openModalBySoumissionId(prev.soumissionId, this.activeTab);
        }
    }

    async handleNextSupplier() {
        if (!this.hasNextSupplier) return;
        const next = this.suppliersForDisplay[this.supplierIndex + 1];
        if (next?.soumissionId) {
            await this.openModalBySoumissionId(next.soumissionId, this.activeTab);
        }
    }

    handleDocumentPreview(evt) {
        evt.stopPropagation();
        const itemKey = evt.currentTarget?.dataset?.itemkey;
        const item = (this.filteredActiveFolderItems || []).find(i => i.itemKey === itemKey) || null;
        if (!item || !item.showExt || !item.provided) {
            this.showToast('Information', 'Aucun aperçu disponible pour cet élément.', 'info');
            return;
        }
        this.selectedPreviewItem = { ...item };
    }

    clearDocumentPreview() {
        this.selectedPreviewItem = null;
    }

    async handleDecisionAction(evt) {
        const decision = evt.currentTarget.dataset.decision;
        if (!decision || !this.soumissionId) return;

        this.pendingDecision = decision;
        this.isDecisionConfirmOpen = true;
    }

    handleConfirmOverlayClick(evt) {
        if (evt.target === evt.currentTarget) {
            this.cancelDecisionAction();
        }
    }

    cancelDecisionAction() {
        if (this.decisionLoading) return;
        this.isDecisionConfirmOpen = false;
        this.pendingDecision = null;
    }

    async confirmDecisionAction() {
        const decision = this.pendingDecision;
        if (!decision || !this.soumissionId) return;

        this.decisionLoading = true;
        try {
            const updated = await updateCommitteeDecision({ soumissionId: this.soumissionId, decision });
            this._suppliers = (this._suppliers || []).map(s => s.soumissionId === this.soumissionId
                ? { ...s, decisionComite: updated }
                : s
            );
            this.selectedSupplier = this.selectedSupplier ? { ...this.selectedSupplier, decisionComite: updated } : this.selectedSupplier;
            this.showToast('Succès', `Décision enregistrée: ${updated}.`, 'success');
        } catch (e) {
            this.showToast('Erreur', e?.body?.message || e?.message || 'Mise à jour impossible.', 'error');
        } finally {
            this.decisionLoading = false;
            this.isDecisionConfirmOpen = false;
            this.pendingDecision = null;
        }
    }

    handleAskComplement() {
        this.activeTab = 'messages';
        this.showToast('Information', 'Onglet Messages ouvert. Demandez les compléments au fournisseur.', 'info');
    }

    openUrl(evt) { const url = evt.currentTarget.dataset.url; if (url) window.open(url, '_blank', 'noopener'); }

    // ── MODIFICATION 3 : computeDisplayAnswer avec support sous-champs ──
    computeDisplayAnswer(item) {
        try {
            const input = (item.inputType || '').toLowerCase();
            if (input === 'checkbox') {
                const v = item.value;
                if (v === true  || v === 'true')  return 'Oui';
                if (v === false || v === 'false') return 'Non';
                return String(v || '');
            }
            if (input === 'string' || input === 'text') {
                // String avec sous-champs : retourner "Label : valeur | Label2 : valeur2"
                if (item.hasSubFields && item.subFieldAnswers && item.subFieldAnswers.length > 0) {
                    return item.subFieldAnswers.map(sf => `${sf.label} : ${sf.value}`).join(' | ');
                }
                return item.value || '';
            }
            if (input === 'file') return item.title || item.name || '';
            return item.value || '';
        } catch (e) { return item.value || ''; }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}