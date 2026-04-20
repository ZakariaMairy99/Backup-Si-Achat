import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import Id from '@salesforce/user/Id';
import getAODetails from '@salesforce/apex/SoumissionAO_Controller.getAODetails';
import saveSoumission from '@salesforce/apex/SoumissionAO_Controller.saveSoumission';
import uploadContentVersion from '@salesforce/apex/SoumissionAO_Controller.uploadContentVersion';
import deleteFile from '@salesforce/apex/SoumissionAO_Controller.deleteFile';
import LABELLE_LOGO from '@salesforce/resourceUrl/laBelle';

const SF_META = {
    text:     { label: 'Texte',       icon: 'utility:text',         color: '#8B1A2F', inputType: 'text'   },
    number:   { label: 'Nombre',      icon: 'utility:number_input', color: '#6A1224', inputType: 'number' },
    currency: { label: 'Devise',      icon: 'utility:currency',     color: '#C9973A', inputType: 'number' },
    percent:  { label: 'Pourcentage', icon: 'utility:percent',      color: '#A8243F', inputType: 'number' },
    date:     { label: 'Date',        icon: 'utility:date_input',   color: '#8B1A2F', inputType: 'date'   },
    boolean:  { label: 'Oui / Non',   icon: 'utility:toggle',       color: '#2E7D52', inputType: 'checkbox' }
};

// Folder display name mapping
const FOLDER_DISPLAY = {
    'Dossier Administratif': 'Administratif',
    'Dossier Technique':     'Technique',
    'Dossier Financier':     'Financier',
};

export default class SoumissionAO extends NavigationMixin(LightningElement) {
    @api recordId;
    logoUrl = LABELLE_LOGO;

    @track aoName         = '';
    @track aoCategory     = '';
    @track aoDateLimiteRaw;
    @track remainingTime  = '';
    @track supplierName   = '';

    @track structure = [];
    @track reponses  = {};
    @track fileNames = {};

    @track isLoaded        = false;
    @track isSubmitted     = false;
    @track activeFolder    = '';
    @track newMessageText  = '';
    @track lastSavedTime   = '';
    @track submissionStatus = 'Nouveau';

    @track showSubmitModal = false;
    @track uploadingParams = {};
    @track isSaving = false;

    // Track which detail rows are open: { [paramName]: boolean }
    @track openDetails = {};

    currentUserId = Id;
    _loading  = false;
    _autoSaveInterval;
    _debounceTimer;
    timerId;
    _isDestroyed = false;

    // =========================================================
    // FAQ
    // =========================================================
    @track activeFaqCategory = 'general';
    @track openFaqId = null;

    faqItems = [
        { id: 1, cat: 'general',   question: 'Comment modifier une réponse après enregistrement du brouillon ?',  answer: 'Vous pouvez modifier vos réponses à tout moment tant que le dossier n\'a pas été soumis définitivement. Cliquez simplement sur le champ à modifier et enregistrez à nouveau votre brouillon.' },
        { id: 2, cat: 'general',   question: 'Pourquoi mon bouton de soumission est-il grisé ?',                   answer: 'Le bouton est activé uniquement lorsque 100% des paramètres sont complétés dans toutes les sections. Consultez le Récapitulatif pour identifier les éléments manquants.' },
        { id: 3, cat: 'general',   question: 'Puis-je travailler sur plusieurs sessions ?',                        answer: 'Oui, votre brouillon est sauvegardé automatiquement toutes les 2 minutes. Vous pouvez revenir à tout moment avant la date de clôture.' },
        { id: 4, cat: 'documents', question: 'Quels formats de fichiers sont acceptés ?',                          answer: 'Les formats acceptés dépendent du document demandé (PDF, Word, Excel). Le format requis est indiqué sous chaque champ de téléchargement.' },
        { id: 5, cat: 'documents', question: 'Puis-je supprimer un document déjà chargé ?',                       answer: 'Oui, une icône × est disponible à côté de chaque document chargé. Le fichier sera supprimé et vous pourrez en charger un nouveau.' },
        { id: 6, cat: 'documents', question: 'Est-il possible de joindre plusieurs fichiers pour un seul paramètre ?', answer: 'Un seul fichier est autorisé par paramètre. Veuillez fusionner vos documents en un seul PDF si vous avez plusieurs pièces à fournir.' },
        { id: 7, cat: 'technique', question: 'Que faire en cas d\'erreur technique lors de la soumission ?',       answer: 'Enregistrez d\'abord votre brouillon, puis réessayez. Si le problème persiste, contactez l\'acheteur via la messagerie en décrivant l\'erreur rencontrée.' },
        { id: 8, cat: 'technique', question: 'Mes données sont-elles sécurisées ?',                                answer: 'Oui, toutes les données sont chiffrées et hébergées sur une infrastructure sécurisée Salesforce. Seul l\'acheteur désigné a accès à votre dossier.' },
    ];

    faqCategoryList = [
        { id: 'general',   label: 'Général' },
        { id: 'documents', label: 'Documents' },
        { id: 'technique', label: 'Technique' },
    ];

    get faqCategories() {
        return this.faqCategoryList.map(c => ({
            ...c,
            btnClass: `faq-cat-btn ${this.activeFaqCategory === c.id ? 'active' : ''}`
        }));
    }

    get filteredFaqData() {
        return this.faqItems
            .filter(f => f.cat === this.activeFaqCategory)
            .map(f => ({
                ...f,
                isOpen:    this.openFaqId === f.id,
                icon:      this.openFaqId === f.id ? '−' : '+',
                itemClass: `faq-item ${this.openFaqId === f.id ? 'open' : ''}`
            }));
    }

    handleFaqCategoryClick(e) {
        this.activeFaqCategory = e.currentTarget.dataset.id;
        this.openFaqId = null;
    }

    handleFaqToggle(e) {
        const id = parseInt(e.currentTarget.dataset.id, 10);
        this.openFaqId = this.openFaqId === id ? null : id;
    }

    goToMessages() {
        this.activeFolder = 'Messages';
    }

    categoryOrderList = ['Dossier Administratif', 'Dossier Technique', 'Dossier Financier', 'Autre'];

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference && !this.recordId) {
            this.recordId = currentPageReference.state.recordId
                || currentPageReference.state.c__recordId;
            if (this.recordId && !this._loading && !this.isLoaded) {
                this.loadConfig();
            }
        }
    }

    connectedCallback() {
        if (this.recordId) this.loadConfig();
        this._autoSaveInterval = setInterval(() => {
            if (!this.isSubmitted && !this._isDestroyed) this.handleSaveDraft(true);
        }, 120000);
    }

    disconnectedCallback() {
        this._isDestroyed = true;
        if (this.timerId) clearInterval(this.timerId);
        if (this._autoSaveInterval) clearInterval(this._autoSaveInterval);
        if (this._debounceTimer) clearTimeout(this._debounceTimer);
    }

    // =========================================================
    // CHARGEMENT
    // =========================================================
    async loadConfig() {
        if (!this.recordId || this._loading) return;
        this._loading = true;
        try {
            this.isLoaded = false;
            this.uploadingParams = {};

            const data = await getAODetails({ recordId: this.recordId });
            if (!data) return;

            this.aoName           = data.Name || 'Appel d\'Offres';
            this.isSubmitted      = data.IsSubmitted || false;
            this.submissionStatus = data.Status || 'Nouveau';
            this.supplierName     = data.SupplierName || '';
            this.aoCategory       = data.Category || 'Catégorie A';
            this.aoDateLimiteRaw  = data.DateLimite;
            this.startCountdown();

            const responsesStr = data.Responses || data.responses;
            if (responsesStr) {
                this.reponses       = JSON.parse(responsesStr);
                this.newMessageText = this.reponses['SUPPORT_MSG'] || '';
            }

            const serverFileNames = data.FileNames || {};
            this.fileNames = { ...serverFileNames };

            Object.entries(this.reponses).forEach(([paramName, val]) => {
                if (this.fileNames[paramName]) return;
                if (typeof val === 'string' && val.startsWith('069')) {
                    this.fileNames[paramName] = 'Document chargé';
                } else if (val && typeof val === 'object') {
                    const fid = val.fileId || val.value || '';
                    if (typeof fid === 'string' && fid.startsWith('069')) {
                        this.fileNames[paramName] = 'Document chargé';
                    }
                }
            });

            const structureRaw = data.Structure || data.structure;
            if (structureRaw) {
                this.structure = typeof structureRaw === 'string'
                    ? JSON.parse(structureRaw)
                    : structureRaw;
            }

            if (this.structure.length > 0 && !this.activeFolder) {
                this.activeFolder = this.structure[0].folderName;
            }

        } catch (e) {
            console.error(e);
            this.showToast('Erreur', 'Erreur lors du chargement', 'error');
        } finally {
            this.isLoaded  = true;
            this._loading  = false;
        }
    }

    // =========================================================
    // COUNTDOWN
    // =========================================================
    startCountdown() {
        this.updateTime();
        this.timerId = setInterval(() => this.updateTime(), 30000);
    }

    updateTime() {
        if (!this.aoDateLimiteRaw) { this.remainingTime = 'Pas de date'; return; }
        const deadline = new Date(this.aoDateLimiteRaw);
        if (isNaN(deadline.getTime())) { this.remainingTime = 'Date invalide'; return; }
        const diff = deadline - new Date();
        if (diff <= 0) { this.remainingTime = 'Clôturé'; return; }
        const days    = Math.floor(diff / (1000 * 60 * 60 * 24));
        const hours   = Math.floor((diff % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60));
        const minutes = Math.floor((diff % (1000 * 60 * 60)) / (1000 * 60));
        this.remainingTime = `${days > 0 ? days + 'j ' : ''}${hours}h ${minutes}m restants`;
    }

    handleAutoSaveDebounced() {
        if (this._isDestroyed || this.isSubmitted) return;
        if (this._debounceTimer) clearTimeout(this._debounceTimer);
        this._debounceTimer = setTimeout(() => {
            if (!this._isDestroyed) this.handleSaveDraft(true);
        }, 5000);
    }

    get formattedDateLimite() {
        if (!this.aoDateLimiteRaw) return '-';
        const d = new Date(this.aoDateLimiteRaw);
        if (isNaN(d.getTime())) return 'Date invalide';
        return new Intl.DateTimeFormat('fr-FR', {
            day: 'numeric', month: 'long', year: 'numeric', hour: '2-digit', minute: '2-digit'
        }).format(d);
    }

    // =========================================================
    // GETTERS DE NAVIGATION
    // =========================================================
    get isActiveFolderView() {
        return !this.isMessagingActive && !this.isFAQActive && !this.isRecapActive;
    }

    get isRecapActive()     { return this.activeFolder === 'Récapitulatif' || this.activeFolder === ''; }
    get isMessagingActive() { return this.activeFolder === 'Messages'; }
    get isFAQActive()       { return this.activeFolder === 'FAQ'; }
    get isFinancialFolder() { return this.activeFolder === 'Dossier Financier'; }

    // =========================================================
    // TABS
    // =========================================================
    get sidebarCategories() {
        const folderTabs = this.structure.map(folder => {
            const { total, done } = this._folderCounts(folder);
            const isActive = this.activeFolder === folder.folderName;
            const isComplete = total > 0 && done === total;
            const pct = total > 0 ? Math.round((done / total) * 100) : 0;
            return {
                name:          folder.folderName,
                displayName:   folder.displayName || folder.folderName,
                isRecapTab:    false,
                isMessagesTab: false,
                isFaqTab:      false,
                progressLabel: `${pct}%`,
                badgeClass:    `tab-badge ${isComplete ? 'complete' : done > 0 ? 'gold' : ''}`,
                className:     `tab ${isActive ? 'active' : ''}`,
                isActive
            };
        });

        return [
            { name: 'Récapitulatif', displayName: 'Récapitulatif', className: `tab ${this.isRecapActive ? 'active' : ''}`,     isActive: this.isRecapActive,     progressLabel: null, isRecapTab: true,  isMessagesTab: false, isFaqTab: false },
            ...folderTabs,
            { name: 'Messages',      displayName: 'Messagerie',       className: `tab ${this.isMessagingActive ? 'active' : ''}`, isActive: this.isMessagingActive, progressLabel: null, isRecapTab: false, isMessagesTab: true,  isFaqTab: false },
            { name: 'FAQ',           displayName: 'FAQ',              className: `tab ${this.isFAQActive ? 'active' : ''}`,       isActive: this.isFAQActive,       progressLabel: null, isRecapTab: false, isMessagesTab: false, isFaqTab: true }
        ];
    }

    // =========================================================
    // SIDE PANEL — PROGRESSION
    // =========================================================
    get folderProgressItems() {
        return this.structure.map(folder => {
            const { total, done } = this._folderCounts(folder);
            const pct        = total > 0 ? Math.round((done / total) * 100) : 0;
            const isComplete = total > 0 && done === total;
            const displayName = FOLDER_DISPLAY[folder.folderName]
                || (folder.displayName || folder.folderName);
            return {
                folderName:  folder.folderName,
                displayName,
                pct,
                fillStyle:   `width:${pct}%`,
                fillClass:   isComplete ? 'fp-fill-complete' : 'fp-fill',
                pctClass:    isComplete ? 'fp-pct-success' : pct === 0 ? 'fp-pct-muted' : 'fp-pct'
            };
        });
    }

    // =========================================================
    // SIDE PANEL — MISSING ITEMS
    // =========================================================
    get missingItems() {
        const items = [];
        const folder = this.structure.find(f => f.folderName === this.activeFolder);
        if (!folder) {
            // Aggregate all missing across all folders
            this.structure.forEach(f => {
                f.sections.forEach(s => {
                    s.params.forEach(p => {
                        if (!this._isDone(p, this.reponses[p.name])) {
                            items.push({ label: p.name, dotClass: 'missing-dot-danger' });
                        }
                    });
                });
            });
        } else {
            folder.sections.forEach(s => {
                s.params.forEach(p => {
                    if (!this._isDone(p, this.reponses[p.name])) {
                        items.push({ label: p.name, dotClass: 'missing-dot-danger' });
                    }
                });
            });
        }
        // Also show other folders with missing items as a summary row
        const otherFoldersMissing = this.structure
            .filter(f => f.folderName !== this.activeFolder)
            .map(f => {
                const { total, done } = this._folderCounts(f);
                const missing = total - done;
                if (missing > 0) {
                    const displayName = FOLDER_DISPLAY[f.folderName] || f.folderName;
                    return { label: `${displayName} (${missing} paramètre${missing > 1 ? 's' : ''})`, dotClass: 'missing-dot-warn' };
                }
                return null;
            })
            .filter(Boolean);

        return [...items, ...otherFoldersMissing];
    }

    get hasMissingItems() {
        return this.missingItems.length > 0;
    }

    // =========================================================
    // VUE DOSSIER ACTIF
    // =========================================================
    get currentFolderSections() {
        const folder = this.structure.find(f => f.folderName === this.activeFolder);
        if (!folder) return [];

        return folder.sections.map(sect => {
            const enrichedParams = sect.params.map(p => this._enrichParam(p));
            const totalCount = enrichedParams.length;
            const doneCount  = enrichedParams.filter(p => p.isDone).length;
            return { ...sect, enrichedParams, totalCount, doneCount };
        });
    }

    // =========================================================
    // ENRICHISSEMENT D'UN PARAMÈTRE
    // =========================================================
    _enrichParam(param) {
        const inputType  = (param.inputType || '').toLowerCase();
        const isFile     = inputType === 'file';
        const isString   = inputType === 'string' || inputType === 'text';
        const isCheckbox = inputType === 'checkbox';

        const sub    = this.reponses[param.name];
        const isDone = this._isDone(param, sub);
        const comment = (sub && typeof sub === 'object') ? (sub.comment || '') : '';

        let fileType = param.fileType || '.pdf';
        if (fileType.toLowerCase() === 'excel')    fileType = '.xls,.xlsx';
        else if (fileType.toLowerCase() === 'pdf') fileType = '.pdf';
        else if (!fileType.startsWith('.'))        fileType = '.' + fileType;

        const rawSubFields   = param.subFields || [];
        const hasSubFields   = rawSubFields.length > 0;
        const enrichedSubFields = hasSubFields ? rawSubFields.map(sf => {
            const meta = SF_META[sf.fieldType] || SF_META['text'];
            let rawVal = '';
            if (sub && sub.subValues && sub.subValues[sf.id] !== undefined && sub.subValues[sf.id] !== null) {
                rawVal = sub.subValues[sf.id];
            }
            const currentValue = (sf.fieldType === 'boolean')
                ? (rawVal === true || rawVal === 'true')
                : (rawVal !== '' ? String(rawVal) : '');
            const placeholder = sf.fieldType === 'currency' ? '0.00'
                : sf.fieldType === 'percent' ? '0'
                : sf.fieldType === 'number'  ? '0'
                : sf.fieldType === 'date'    ? 'JJ/MM/AAAA'
                : '';
            return {
                ...sf,
                icon:        meta.icon,
                iconStyle:   `background:${meta.color};`,
                isBoolean:   sf.fieldType === 'boolean',
                isDate:      sf.fieldType === 'date',
                isCurrency:  sf.fieldType === 'currency',
                isPercent:   sf.fieldType === 'percent',
                isTextInput: sf.fieldType !== 'boolean' && sf.fieldType !== 'date'
                             && sf.fieldType !== 'currency' && sf.fieldType !== 'percent',
                currentValue,
                placeholder,
                sfKey: 'sfr-' + sf.id
            };
        }) : [];

        const commentLength = comment ? comment.length : 0;
        const isUploading   = Object.prototype.hasOwnProperty.call(this.uploadingParams, param.name)
            ? !!this.uploadingParams[param.name] : false;
        const showSuccessBadge = isFile && isDone && !isUploading;
        const fileName = this.fileNames[param.name] || 'Fichier chargé';

        // Detail row state
        const isDetailOpen  = !!this.openDetails[param.name];
        const detailRowKey  = 'detail-' + param.name;
        const expandBtnClass  = `expand-btn${isDetailOpen ? ' open' : ''}`;
        const expandIconClass = `expand-icon${isDetailOpen ? ' open' : ''}`;

        // Whether the detail panel has something to show
        const hasAideOrTemplate = !!(param.description || param.templateUrl || param.templateId);

        return {
            ...param,
            isFile, isString, isCheckbox, hasSubFields, enrichedSubFields,
            helpText:     param.description || '',
            fileType,
            templateUrl:  param.templateUrl  || null,
            templateId:   param.templateId   || null,
            hasTemplate:  !!(param.templateUrl || param.templateId),
            templateName: param.templateName || 'Consulter le modèle',
            isDone, isUploading, showSuccessBadge, fileName,
            subFieldCount: String(enrichedSubFields.length),
            currentValue: isString && !hasSubFields
                ? (sub && typeof sub === 'object' ? sub.value || '' : sub || '')
                : (isCheckbox ? (sub === true || (sub && sub.value === true)) : ''),
            comment,
            commentLength,
            statusLabel: isDone ? 'Complété' : 'Manquant',
            statusClass: `badge ${isDone ? 'badge-ok' : 'badge-miss'}`,
            rowClass:    isDone ? 'row-done' : '',
            // Detail expand
            isDetailOpen,
            detailRowKey,
            expandBtnClass,
            expandIconClass,
            hasAideOrTemplate
        };
    }

    // =========================================================
    // TOGGLE DETAIL ROW
    // =========================================================
    handleToggleDetail(e) {
        const name = e.currentTarget.dataset.name;
        const current = !!this.openDetails[name];
        this.openDetails = { ...this.openDetails, [name]: !current };
    }

    // =========================================================
    // CALCUL COMPLÉTION
    // =========================================================
    _isDone(param, sub) {
        const t = (param.inputType || '').toLowerCase();
        if (t === 'file') {
            if (!sub) return false;
            if (typeof sub === 'string') return sub.startsWith('069');
            if (typeof sub === 'object') {
                const fid = sub.fileId || sub.value || '';
                return typeof fid === 'string' && fid.startsWith('069');
            }
            return false;
        }
        const val = (sub && typeof sub === 'object') ? sub.value : sub;
        if (t === 'checkbox') return true;
        if (t === 'string' || t === 'text') {
            const rawSF = param.subFields || [];
            if (rawSF.length === 0) {
                const v = val && typeof val === 'object' ? (val.value || '') : (val || '');
                return !!(v && String(v).trim());
            }
            const subValues = (sub && sub.subValues) ? sub.subValues : {};
            return rawSF.every(sf => {
                const v = subValues[sf.id];
                if (sf.fieldType === 'boolean') return v === true || v === false;
                return v !== undefined && v !== '' && v !== null;
            });
        }
        return false;
    }

    // =========================================================
    // STATISTIQUES GLOBALES
    // =========================================================
    _folderCounts(folder) {
        let total = 0, done = 0;
        (folder.sections || []).forEach(sect => {
            (sect.params || []).forEach(p => {
                total++;
                if (this._isDone(p, this.reponses[p.name])) done++;
            });
        });
        return { total, done };
    }

    get totalParamsCount() {
        return this.structure.reduce((acc, f) => {
            f.sections.forEach(s => acc += s.params.length);
            return acc;
        }, 0);
    }

    get globalProgress() {
        let total = 0, done = 0;
        this.structure.forEach(folder => {
            const c = this._folderCounts(folder);
            total += c.total; done += c.done;
        });
        return total === 0 ? 0 : Math.round((done / total) * 100);
    }

    get globalProgressLabel() {
        let total = 0, done = 0;
        this.structure.forEach(folder => {
            const c = this._folderCounts(folder);
            total += c.total; done += c.done;
        });
        return `${done} / ${total} complétés`;
    }

    get progressStyle() { return `width:${this.globalProgress}%`; }

    get folderOverviewStats() {
        return this.structure.map(folder => {
            const { total, done } = this._folderCounts(folder);
            const files  = { total: 0, done: 0 };
            const fields = { total: 0, done: 0 };
            folder.sections.forEach(sect => {
                sect.params.forEach(p => {
                    const t      = (p.inputType || '').toLowerCase();
                    const isDone = this._isDone(p, this.reponses[p.name]);
                    if (t === 'file') { files.total++;  if (isDone) files.done++;  }
                    else              { fields.total++; if (isDone) fields.done++; }
                });
            });
            const messages = [];
            if (fields.total > 0) messages.push(fields.done === fields.total ? 'Toutes les questions complétées' : `${fields.total - fields.done} question(s) à compléter`);
            if (files.total > 0)  messages.push(files.done === files.total   ? 'Tous les documents chargés'       : `${files.total - files.done} document(s) manquant(s)`);
            else                  messages.push('Pas de pièce jointe supplémentaire');
            const isComplete = total > 0 && done === total;
            return {
                folderNum:   folder.folderNum,
                folderName:  folder.folderName,
                messages, isComplete,
                statusLabel: isComplete ? 'COMPLÉTÉ' : 'À SAISIR',
                statusClass: `badge ${isComplete ? 'badge-ok' : 'badge-miss'}`
            };
        });
    }

    get isSubmitDisabled() {
        if (this.isSubmitted) return true;
        if (this.structure.length === 0) return true;
        return this.folderOverviewStats.some(s => !s.isComplete);
    }

    get submitButtonLabel() {
        return this.isSubmitted ? 'Dossier Soumis' : 'Soumettre le dossier final';
    }

    get submitButtonTooltip() {
        if (this.isSubmitted) return 'Dossier déjà soumis';
        const missing = this.folderOverviewStats.filter(s => !s.isComplete);
        if (missing.length === 0) return 'Prêt à soumettre — cliquez pour confirmer';
        return `${missing.length} section(s) incomplète(s) : ${missing.map(s => s.folderName).join(', ')}`;
    }

    get completedFoldersCount() { return this.folderOverviewStats.filter(s => s.isComplete).length; }
    get totalFoldersCount()     { return this.folderOverviewStats.length; }

    get lastSaveClass() {
        return `last-save-time-text${this.isSaving ? ' saving' : ''}`;
    }

    // =========================================================
    // TOTAL FINANCIER
    // =========================================================
    _parseNumeric(raw) {
        if (raw === undefined || raw === null || raw === '') return NaN;
        return parseFloat(String(raw).replace(/\s/g, '').replace(',', '.'));
    }

    get totalFinancialPrice() {
        let total = 0;
        const fin = this.structure.find(f => f.folderName === 'Dossier Financier');
        if (!fin) return 0;
        fin.sections.forEach(sect => {
            sect.params.forEach(p => {
                const t   = (p.inputType || '').toLowerCase();
                const sub = this.reponses[p.name];
                if (t === 'file' || t === 'checkbox') return;
                if (p.subFields && p.subFields.length > 0) {
                    const subValues = (sub && sub.subValues) ? sub.subValues : {};
                    p.subFields.forEach(sf => {
                        const v = this._parseNumeric(subValues[sf.id]);
                        if (isNaN(v)) return;
                        if (sf.fieldType === 'currency') total += v;
                    });
                } else {
                    const raw = sub && typeof sub === 'object' ? (sub.value || '') : (sub || '');
                    const v   = this._parseNumeric(raw);
                    if (!isNaN(v)) total += v;
                }
            });
        });
        return total;
    }

    get formattedTotalPrice() {
        return new Intl.NumberFormat('fr-FR', { style: 'currency', currency: 'MAD' }).format(this.totalFinancialPrice);
    }

    // =========================================================
    // HANDLERS UI
    // =========================================================
    handleFolderTabClick(e) {
        this.activeFolder = e.currentTarget.dataset.id;
        this.openDetails  = {}; // reset expand state when switching tabs
        window.scrollTo({ top: 0, behavior: 'smooth' });
    }

    handleGoToFolder(e) {
        const target = e.currentTarget.dataset.id;
        if (target) {
            this.activeFolder = target;
            this.openDetails  = {};
            window.scrollTo({ top: 0, behavior: 'smooth' });
        }
    }

    get navigationInfo() {
        const tabs = this.sidebarCategories;
        const currentIdx = tabs.findIndex(t => t.name === this.activeFolder);
        return {
            prev: currentIdx > 0 ? tabs[currentIdx - 1] : null,
            next: currentIdx >= 0 && currentIdx < tabs.length - 1 ? tabs[currentIdx + 1] : null
        };
    }

    handleMsgInputChange(e) {
        this.newMessageText = e.target.value;
        this.reponses = { ...this.reponses, SUPPORT_MSG: this.newMessageText };
    }

    handleInputChange(e) {
        const name = e.target.dataset.name;
        const val  = e.target.type === 'checkbox' ? e.target.checked : e.target.value;
        const existing        = this.reponses[name];
        const existingComment = (existing && typeof existing === 'object') ? (existing.comment || '') : '';
        if (existing && typeof existing === 'object') {
            this.reponses = { ...this.reponses, [name]: { ...existing, value: val } };
        } else {
            this.reponses = { ...this.reponses, [name]: existingComment ? { value: val, comment: existingComment } : val };
        }
        this.handleAutoSaveDebounced();
    }

    handleCommentChange(e) {
        const name    = e.target.dataset.name;
        const comment = e.target.value;
        const existing = this.reponses[name];
        if (existing && typeof existing === 'object') {
            this.reponses = { ...this.reponses, [name]: { ...existing, comment } };
        } else if (typeof existing === 'string' && existing.startsWith('069')) {
            this.reponses = { ...this.reponses, [name]: { fileId: existing, comment } };
        } else {
            this.reponses = { ...this.reponses, [name]: { value: existing || '', comment } };
        }
        this.handleAutoSaveDebounced();
    }

    handleSubFieldInput(e) {
        const name   = e.currentTarget.dataset.name;
        const sfId   = e.currentTarget.dataset.sfid;
        const sfType = e.currentTarget.dataset.sftype || 'text';
        if (e.target.type === 'checkbox') {
            const value   = e.target.checked;
            const current = this.reponses[name] || { subValues: {} };
            this.reponses = { ...this.reponses, [name]: { ...current, subValues: { ...(current.subValues || {}), [sfId]: value } } };
            this.handleAutoSaveDebounced();
            return;
        }
        let raw = e.target.value;
        if (['currency', 'number', 'percent'].includes(sfType)) {
            const cleaned = raw.replace(/[^0-9.,-]/g, '');
            if (cleaned !== raw) { e.target.value = cleaned; raw = cleaned; }
        }
        const current   = this.reponses[name] || { subValues: {} };
        const subValues = { ...(current.subValues || {}), [sfId]: raw };
        this.reponses   = { ...this.reponses, [name]: { ...current, subValues } };
        this.handleAutoSaveDebounced();
    }

    handlePreviewTemplate(e) {
        const templateUrl = e.currentTarget.dataset.url;
        const docId       = e.currentTarget.dataset.id;
        if (templateUrl) {
            window.open(templateUrl, '_blank');
        } else if (docId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__namedPage',
                attributes: { pageName: 'filePreview' },
                state: { selectedRecordId: docId }
            });
        }
    }

    // =========================================================
    // UPLOAD / SUPPRESSION FICHIER
    // =========================================================
    async handleCustomFileUpload(e) {
        const name = e.target.dataset.name;
        const file = e.target.files[0];
        if (!file) return;

        this.uploadingParams = { ...this.uploadingParams, [name]: true };

        try {
            const existing = this.reponses[name];
            let oldFileId       = null;
            let existingComment = '';

            if (existing && typeof existing === 'string' && existing.startsWith('069')) {
                oldFileId = existing;
            } else if (existing && typeof existing === 'object') {
                oldFileId       = existing.fileId || existing.value || null;
                existingComment = existing.comment || '';
            }

            if (oldFileId && typeof oldFileId === 'string' && oldFileId.startsWith('069')) {
                await deleteFile({ contentDocumentId: oldFileId }).catch(err => console.error('deleteFile error:', err));
            }

            const ext           = file.name.includes('.') ? file.name.substring(file.name.lastIndexOf('.')) : '';
            const cleanSupplier = (this.supplierName || 'fournisseur').replace(/[^a-z0-9]/gi, '_').toLowerCase();
            const cleanParam    = name.replace(/[^a-z0-9]/gi, '_').toLowerCase();
            const newFileName   = `${cleanParam}_${cleanSupplier}${ext}`;

            const reader = new FileReader();
            reader.onload = async () => {
                try {
                    const base64 = reader.result.split(',')[1];
                    const docId  = await uploadContentVersion({ fileName: newFileName, base64Data: base64 });
                    this.reponses  = { ...this.reponses, [name]: existingComment ? { fileId: docId, comment: existingComment } : docId };
                    this.fileNames = { ...this.fileNames, [name]: newFileName };
                    this.showToast('Succès', `Fichier chargé : ${newFileName}`, 'success');
                } catch (uploadErr) {
                    console.error('uploadContentVersion error:', uploadErr);
                    this.showToast('Erreur', 'Erreur lors de l\'upload du fichier', 'error');
                } finally {
                    const updated = { ...this.uploadingParams };
                    delete updated[name];
                    this.uploadingParams = updated;
                }
            };

            reader.onerror = () => {
                this.showToast('Erreur', 'Impossible de lire le fichier', 'error');
                const updated = { ...this.uploadingParams };
                delete updated[name];
                this.uploadingParams = updated;
            };

            reader.readAsDataURL(file);

        } catch (err) {
            console.error('handleCustomFileUpload error:', err);
            this.showToast('Erreur', 'Erreur lors de la préparation du fichier', 'error');
            const updated = { ...this.uploadingParams };
            delete updated[name];
            this.uploadingParams = updated;
        }
    }

    async handleRemoveFile(e) {
        const name = e.currentTarget.dataset.name;
        const existing = this.reponses[name];
        const fileId = (existing && typeof existing === 'object')
            ? (existing.fileId || existing.value || '')
            : (existing || '');
        const existingComment = (existing && typeof existing === 'object') ? (existing.comment || '') : '';
        try {
            this.isLoaded = false;
            if (fileId && typeof fileId === 'string' && fileId.startsWith('069')) {
                await deleteFile({ contentDocumentId: fileId });
            }
            this.reponses  = { ...this.reponses, [name]: existingComment ? { fileId: '', comment: existingComment } : '' };
            this.fileNames = { ...this.fileNames, [name]: '' };
            this.showToast('Succès', 'Fichier supprimé', 'success');
        } catch (err) {
            console.error('handleRemoveFile error:', err);
            this.showToast('Erreur', 'Impossible de supprimer le fichier', 'error');
        } finally {
            this.isLoaded = true;
        }
    }

    // =========================================================
    // SAUVEGARDE & SOUMISSION
    // =========================================================
    async handleSaveDraft(isSilent = false) {
        try {
            if (!isSilent) this.isLoaded = false;
            this.isSaving = true;
            const soumId = await saveSoumission({
                recordId:     this.recordId,
                jsonReponses: JSON.stringify(this.reponses),
                status:       'Brouillon'
            });
            this.recordId         = soumId;
            this.submissionStatus = 'Brouillon';
            const now = new Date();
            this.lastSavedTime = now.toLocaleDateString('fr-FR') + ' à ' + now.toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });
            if (!isSilent) this.showToast('Succès', 'Brouillon enregistré', 'success');
        } catch (err) {
            console.error('handleSaveDraft error:', err);
            if (!isSilent) this.showToast('Erreur', 'Impossible d\'enregistrer', 'error');
        } finally {
            this.isLoaded = true;
            setTimeout(() => { this.isSaving = false; }, 1000);
        }
    }

    handleSubmit() {
        this.showSubmitModal = true;
    }

    handleCancelSubmit() {
        this.showSubmitModal = false;
    }

    handleModalOverlayClick(e) {
        if (e.target === e.currentTarget) this.showSubmitModal = false;
    }

    async handleConfirmSubmit() {
        this.showSubmitModal = false;
        try {
            this.isLoaded = false;
            const soumId = await saveSoumission({
                recordId:     this.recordId,
                jsonReponses: JSON.stringify(this.reponses),
                status:       'Soumis'
            });
            this.recordId         = soumId;
            this.isSubmitted      = true;
            this.submissionStatus = 'Soumis';
            this.showToast('Succès', 'Dossier soumis avec succès', 'success');
            window.scrollTo({ top: 0, behavior: 'smooth' });
        } catch (err) {
            console.error('handleConfirmSubmit error:', err);
            this.showToast('Erreur', 'Erreur lors de la soumission', 'error');
        } finally {
            this.isLoaded = true;
        }
    }

    navigateToSubmissionDetail() {
        if (!this.recordId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: '/soumission?recordId=' + this.recordId }
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}