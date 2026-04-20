import { LightningElement, track, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getMetadataStandards from '@salesforce/apex/ConfigurationAO_Controller.getMetadataStandards';
import getSavedConfig from '@salesforce/apex/ConfigurationAO_Controller.getSavedConfig';
import saveConfig from '@salesforce/apex/ConfigurationAO_Controller.saveConfig';
import createPublicLink from '@salesforce/apex/ConfigurationAO_Controller.createPublicLink';

import STATUS_FIELD from '@salesforce/schema/Appel_Offres__c.Status__c';

export default class ConfigurationAO extends NavigationMixin(LightningElement) {
    @api recordId;
    @track isConfigMode = false;
    @track activeFolder = 'Dossier Administratif';
    @track selectedDocName = null;
    @track isLoaded = false;
    @track expandedFolders = {};
    @track isModalOpen = false;
    @track selectedFolderForModal = '';
    @track draggedItemName = null;
    @track isCreationMode = false;
    @track tempDoc = {};

    // --- SECTION STATE ---
    @track sections = {};           // { folderName: [ { id, name, order } ] }
    @track isSectionModalOpen = false;
    @track newSectionName = '';
    @track draggedSectionId = null;
    @track dragOverSectionId = null;
    @track draggedFromSectionId = null;  // section source lors du drag d'un paramètre

    @wire(getRecord, { recordId: '$recordId', fields: [STATUS_FIELD] })
    aoRecord;

    categoryOrderList = [
        'Dossier Administratif',
        'Dossier Technique',
        'Dossier Financier',
        'Autre'
    ];

    @track catalog = [];
    @track selectedDocs = [];
    backupSelectedDocs = [];
    backupSections = {};
    draggedItemIndex = null;

    catIcons = {
        'Dossier Administratif': 'doctype:folder',
        'Dossier Technique': 'doctype:folder',
        'Dossier Financier': 'doctype:folder',
        'Autre': 'doctype:folder'
    };

    typeIcons = {
        'File': 'utility:upload',
        'String': 'utility:text_template',
        'Checkbox': 'utility:check'
    };

    typeLabels = {
        'File': 'Fichier',
        'String': 'Champs à saisir',
        'Checkbox': 'Case à cocher'
    };

    fileExtensionOptions = [
        { label: 'PDF', value: '.pdf', icon: 'doctype:pdf' },
        { label: 'Excel', value: '.xlsx', icon: 'doctype:excel' },
        { label: 'CSV', value: '.csv', icon: 'doctype:csv' }
    ];

    // Types de sous-champs disponibles pour les paramètres "Champ à saisir"
    subFieldTypes = [
        { label: 'Texte',        value: 'text',     icon: 'utility:text',         color: '#3b82f6' },
        { label: 'Nombre',       value: 'number',   icon: 'utility:number_input', color: '#8b5cf6' },
        { label: 'Devise',       value: 'currency',  icon: 'utility:currency',    color: '#f59e0b' },
        { label: 'Pourcentage',  value: 'percent',  icon: 'utility:percent',      color: '#10b981' },
        { label: 'Date',         value: 'date',     icon: 'utility:date_input',   color: '#ef4444' },
        { label: 'Oui / Non',    value: 'boolean',  icon: 'utility:toggle',       color: '#06b6d4' }
    ];

    // Etat du constructeur de sous-champs
    @track newSubFieldLabel = '';
    @track newSubFieldType  = 'text';

    get todayDate() {
        return new Intl.DateTimeFormat('fr-FR', { day: 'numeric', month: 'long', year: 'numeric' }).format(new Date());
    }

    get isDraft() {
        const status = getFieldValue(this.aoRecord.data, STATUS_FIELD);
        return status === 'En cours de création';
    }

    async connectedCallback() {
        try {
            const catalogData = await getMetadataStandards();
            this.catalog = catalogData.map(item => ({ ...item, isStandard: true }));

            const saved = await getSavedConfig({ recordId: this.recordId });
            if (saved && saved !== '') {
                const parsed = JSON.parse(saved);

                // Support ancien format (tableau) ou nouveau format (objet avec docs + sections)
                if (Array.isArray(parsed)) {
                    this.selectedDocs = parsed.map(doc => {
                        let updatedDoc = { ...doc };
                        if (doc.isStandard) {
                            const stdRef = this.catalog.find(c => c.name === doc.name);
                            if (stdRef) updatedDoc.description = stdRef.description;
                        }
                        if (updatedDoc.inputType !== 'File' && updatedDoc.fileType) {
                            updatedDoc.fileType = '';
                        }
                        return updatedDoc;
                    });
                    this.sections = {};
                } else {
                    this.selectedDocs = (parsed.docs || []).map(doc => {
                        let updatedDoc = { ...doc };
                        if (doc.isStandard) {
                            const stdRef = this.catalog.find(c => c.name === doc.name);
                            if (stdRef) updatedDoc.description = stdRef.description;
                        }
                        if (updatedDoc.inputType !== 'File' && updatedDoc.fileType) {
                            updatedDoc.fileType = '';
                        }
                        return updatedDoc;
                    });
                    this.sections = parsed.sections || {};
                }
                this.isConfigMode = false;
            }
            this.isLoaded = true;
        } catch (e) {
            console.error('Error in connectedCallback:', e);
            this.isLoaded = true;
        }
    }

    // ==================== GETTERS GENERAUX ====================

    get categoryNumbers() {
        const activeCats = this.categoryOrderList.filter(cat =>
            this.selectedDocs.some(d => d.folder === cat)
        );
        let map = {};
        activeCats.forEach((cat, index) => {
            map[cat] = index + 1;
        });
        return map;
    }

    get filteredFolders() {
        const catNums = this.categoryNumbers;
        return Object.keys(catNums).map(name => ({
            name,
            displayName: `${catNums[name]}. ${name}`,
            icon: this.catIcons[name],
            count: this.selectedDocs.filter(d => d.folder === name).length,
            docs: this.selectedDocs.filter(d => d.folder === name)
        }));
    }

    get folderCategories() {
        const catNums = this.categoryNumbers;
        return this.categoryOrderList.map(name => {
            const allDocs = this.selectedDocs
                .filter(d => d.folder === name)
                .sort((a, b) => (a.order || 999) - (b.order || 999));
            const displayDocs = allDocs.slice(0, 2).map(d => ({
                ...d,
                documentIcon: this.getDocumentIcon(d)
            }));
            const remainingCount = allDocs.length - 2;
            const folderNum = catNums[name];
            const displayName = folderNum ? `${folderNum}. ${name}` : name;

            return {
                name,
                displayName,
                icon: this.catIcons[name],
                cardClassName: `folder-card ${this.activeFolder === name ? 'active' : ''}`,
                isActive: this.activeFolder === name,
                count: allDocs.length,
                docs: displayDocs,
                hasMore: remainingCount > 0,
                moreCount: remainingCount
            };
        });
    }

    // ==================== GETTERS SECTIONS ====================

    /** Sections du dossier actif, triées par order */
    get activeFolderSections() {
        return (this.sections[this.activeFolder] || []).slice().sort((a, b) => (a.order || 0) - (b.order || 0));
    }

    /** Numéro du dossier actif */
    get activeFolderNum() {
        return this.categoryNumbers[this.activeFolder];
    }

    get hasSections() {
        return (this.sections[this.activeFolder] || []).length > 0;
    }

    /**
     * Liste PLATE pour le template LWC (pas de tableaux imbriqués).
     * Chaque élément est soit une ligne "section-header", soit une ligne "param", soit une ligne "empty-section".
     * rowType: 'section-header' | 'param' | 'empty-section' | 'no-section-label'
     */
    get flatRows() {
        if (!this.activeFolder) return [];

        const folderNum = this.activeFolderNum;
        const sects = this.activeFolderSections;

        // Tous les items du dossier actif
        const std = this.catalog.filter(i => i.folder === this.activeFolder);
        const custom = this.selectedDocs.filter(d => d.folder === this.activeFolder && !d.isStandard);

        const allItems = [...std, ...custom].map(item => {
            const savedDoc = this.selectedDocs.find(d => d.name === item.name);
            return { ...item, ...(savedDoc || {}), isSelected: !!savedDoc };
        });

        const rows = [];

        // --- Items sans section (groupe "non classés") ---
        const noSectItems = allItems
            .filter(i => !i.sectionId || !sects.find(s => s.id === i.sectionId))
            .sort((a, b) => (a.order || 999) - (b.order || 999));

        if (noSectItems.length > 0 || sects.length === 0) {
            // Label "non classés" uniquement si des sections existent
            if (sects.length > 0) {
                rows.push({
                    rowType: 'no-section-label',
                    rowKey: 'label-no-section',
                    sectionId: 'no-section'
                });
            }
            noSectItems.forEach((item, itemIdx) => {
                const displayOrder = folderNum ? String(folderNum) + '.' + String(itemIdx + 1) : String(itemIdx + 1);
                rows.push({
                    rowType: 'param',
                    rowKey: 'param-' + item.name,
                    sectionId: 'no-section',
                    name: item.name,
                    displayOrder: displayOrder,
                    isSelected: item.isSelected,
                    typeLabel: this.typeLabels[item.inputType] || item.inputType,
                    cardClass: 'doc-card' + (item.isSelected ? ' selected' : '') + (this.draggedItemName === item.name ? ' dragging' : ''),
                    documentIcon: this.getDocumentIcon(item),
                    isStandard: item.isStandard || false
                });
            });
            if (noSectItems.length === 0 && sects.length === 0) {
                // Aucun item du tout : zone drop vide sans section
                rows.push({
                    rowType: 'empty-section',
                    rowKey: 'empty-no-section',
                    sectionId: 'no-section'
                });
            }
        }

        // --- Sections nommées ---
        sects.forEach((sect, sectIdx) => {
            const sectNum = sectIdx + 1;
            const sectDisplayNum = folderNum ? String(folderNum) + '.' + String(sectNum) : String(sectNum);
            const sectDragClass = 'section-block' + (this.dragOverSectionId === sect.id ? ' drag-over-section' : '') + (this.draggedSectionId === sect.id ? ' dragging-section' : '');

            const sectItems = allItems
                .filter(i => i.sectionId === sect.id)
                .sort((a, b) => (a.order || 999) - (b.order || 999));

            // Compter pour l'affichage dans l'en-tête
            const sectItemCount = String(sectItems.length);

            rows.push({
                rowType: 'section-header',
                rowKey: 'sect-' + sect.id,
                sectionId: sect.id,
                sectionName: sect.name,
                sectionDisplayNum: sectDisplayNum,
                sectionDragClass: sectDragClass,
                sectionItemCount: sectItemCount
            });

            if (sectItems.length === 0) {
                rows.push({
                    rowType: 'empty-section',
                    rowKey: 'empty-' + sect.id,
                    sectionId: sect.id
                });
            } else {
                sectItems.forEach((item, itemIdx) => {
                    const displayOrder = sectDisplayNum + '.' + String(itemIdx + 1);
                    rows.push({
                        rowType: 'param',
                        rowKey: 'param-' + item.name,
                        sectionId: sect.id,
                        name: item.name,
                        displayOrder: displayOrder,
                        isSelected: item.isSelected,
                        typeLabel: this.typeLabels[item.inputType] || item.inputType,
                        cardClass: 'doc-card' + (item.isSelected ? ' selected' : '') + (this.draggedItemName === item.name ? ' dragging' : ''),
                        documentIcon: this.getDocumentIcon(item),
                        isStandard: item.isStandard || false
                    });
                });
            }
        });

        return rows;
    }

    /** Items sans section pour le template */
    get noSectionItems() {
        return this.flatRows.filter(r => r.rowType === 'param' && r.sectionId === 'no-section');
    }

    /** Vrai si le groupe "sans section" est vide ET qu'il n'y a aucune section */
    get noSectionEmpty() {
        return this.noSectionItems.length === 0 && this.activeFolderSections.length === 0;
    }

    /**
     * Sections nommées enrichies pour le template.
     * Chaque section contient ses propres items dans un tableau JS plat —
     * le for:each imbriqué dans le template itère sur sect.items (tableau simple d'objets plats).
     */
    get sectionBlocks() {
        const sects = this.activeFolderSections;
        const folderNum = this.activeFolderNum;

        return sects.map((sect, sectIdx) => {
            const sectNum = sectIdx + 1;
            const sectDisplayNum = folderNum
                ? String(folderNum) + '.' + String(sectNum)
                : String(sectNum);
            const sectDragClass = 'section-block'
                + (this.dragOverSectionId === sect.id ? ' drag-over-section' : '')
                + (this.draggedSectionId === sect.id ? ' dragging-section' : '');

            const items = this.flatRows.filter(r => r.rowType === 'param' && r.sectionId === sect.id);

            return {
                sectionId: sect.id,
                sectionName: sect.name,
                sectionDisplayNum: sectDisplayNum,
                sectionDragClass: sectDragClass,
                sectionItemCount: String(items.length),
                isEmpty: items.length === 0,
                items: items
            };
        });
    }

    // ==================== GETTER EXISTANT (non modifié) ====================

    get currentItems() {
        const std = this.catalog.filter(i => i.folder === this.activeFolder);
        const custom = this.selectedDocs.filter(d => d.folder === this.activeFolder && !d.isStandard);

        let allItems = [...std, ...custom].map(item => {
            const savedDoc = this.selectedDocs.find(d => d.name === item.name);
            return {
                ...item,
                ...(savedDoc || {}),
                isSelected: !!savedDoc
            };
        });

        allItems.sort((a, b) => {
            const orderA = a.order !== undefined ? a.order : 999;
            const orderB = b.order !== undefined ? b.order : 999;
            return orderA - orderB;
        });

        const folderNum = this.categoryNumbers[this.activeFolder];

        return allItems.map((item, index) => ({
            ...item,
            displayOrder: folderNum ? `${folderNum}.${index + 1}` : '',
            typeLabel: this.typeLabels[item.inputType] || item.inputType,
            cardClass: `doc-card ${item.isSelected ? 'selected' : ''} ${this.draggedItemName === item.name ? 'dragging' : ''}`,
            documentIcon: this.getDocumentIcon(item),
            inputTypeClass: `type-${item.inputType?.toLowerCase().replace(/\s+/g, '-') || 'file'}`
        }));
    }

    get selectedDocForDetail() {
        if (this.isCreationMode) {
            const extOpt = this.fileExtensionOptions.find(opt => opt.value === this.tempDoc.fileType);
            return {
                ...this.tempDoc,
                typeLabel: this.typeLabels[this.tempDoc.inputType] || this.tempDoc.inputType,
                extensionLabel: extOpt ? extOpt.label : (this.tempDoc.fileType ? this.tempDoc.fileType.replace('.', '') : ''),
                documentIcon: this.getDocumentIcon(this.tempDoc),
                isNew: true
            };
        }
        const doc = this.selectedDocs.find(d => d.name === this.selectedDocName);
        if (!doc) return null;

        const extOpt = this.fileExtensionOptions.find(opt => opt.value === doc.fileType);

        return {
            ...doc,
            typeLabel: this.typeLabels[doc.inputType] || doc.inputType,
            extensionLabel: extOpt ? extOpt.label : (doc.fileType ? doc.fileType.replace('.', '') : ''),
            documentIcon: this.getDocumentIcon(doc),
            iconStyle: `background: ${this.getDocumentIconColor(doc)};`,
            isNew: false
        };
    }

    get isDetailFileType() {
        return this.selectedDocForDetail?.inputType === 'File';
    }

    get enrichedInputOptions() {
        return Object.keys(this.typeLabels).map(key => ({
            label: this.typeLabels[key],
            value: key,
            icon: this.typeIcons[key],
            isSelected: this.selectedDocForDetail?.inputType === key,
            computedClassName: `option-item ${this.selectedDocForDetail?.inputType === key ? 'selected' : ''}`
        }));
    }

    get enrichedFileExtensionOptions() {
        return this.fileExtensionOptions.map(opt => ({
            ...opt,
            isSelected: this.selectedDocForDetail?.fileType === opt.value,
            computedClassName: `option-item ${this.selectedDocForDetail?.fileType === opt.value ? 'selected' : ''}`
        }));
    }

    get isDetailStringType() {
        return this.selectedDocForDetail?.inputType === 'String';
    }

    // Sous-champs du doc actuel enrichis pour le template
    get currentSubFields() {
        const doc = this.selectedDocForDetail;
        if (!doc) return [];
        const fields = doc.subFields || [];
        return fields.map(f => {
            const typeDef = this.subFieldTypes.find(t => t.value === f.fieldType) || this.subFieldTypes[0];
            return {
                ...f,
                typeLabel: typeDef.label,
                icon: typeDef.icon,
                iconStyle: 'background:' + typeDef.color + ';',
                rowKey: 'sf-' + f.id
            };
        });
    }

    get hasSubFields() {
        return this.currentSubFields.length > 0;
    }

    // Types disponibles enrichis pour le select dans le builder
    get enrichedSubFieldTypes() {
        return this.subFieldTypes.map(t => ({
            ...t,
            isSelected: this.newSubFieldType === t.value,
            computedClassName: 'sf-type-option' + (this.newSubFieldType === t.value ? ' selected' : '')
        }));
    }

    get newSubFieldTypeLabel() {
        const t = this.subFieldTypes.find(x => x.value === this.newSubFieldType);
        return t ? t.label : 'Texte';
    }

    get newSubFieldTypeIcon() {
        const t = this.subFieldTypes.find(x => x.value === this.newSubFieldType);
        return t ? t.icon : 'utility:text';
    }

    get modalParams() {
        if (!this.selectedFolderForModal) return [];
        const folderNum = this.categoryNumbers[this.selectedFolderForModal];
        const sects = (this.sections[this.selectedFolderForModal] || []).slice().sort((a, b) => (a.order || 0) - (b.order || 0));

        const docs = this.selectedDocs.filter(d => d.folder === this.selectedFolderForModal);

        let result = [];

        sects.forEach((sect, sectIdx) => {
            const sectDisplayNum = folderNum ? `${folderNum}.${sectIdx + 1}` : `${sectIdx + 1}`;
            // Ligne de section
            result.push({
                isSection: true,
                isSectionRow: true,
                name: sect.name,
                displayOrder: sectDisplayNum,
                _key: `sect-${sect.id}`
            });
            // Docs de cette section
            const sectDocs = docs
                .filter(d => d.sectionId === sect.id)
                .sort((a, b) => (a.order || 999) - (b.order || 999));
            sectDocs.forEach((d, itemIdx) => {
                result.push({
                    ...d,
                    isSection: false,
                    displayOrder: `${sectDisplayNum}.${itemIdx + 1}`,
                    typeLabel: this.typeLabels[d.inputType] || d.inputType,
                    documentIcon: this.getDocumentIcon(d),
                    isCheckbox: d.inputType === 'Checkbox',
                    isFile: d.inputType === 'File',
                    formattedDate: this.todayDate,
                    _key: `doc-${d.name}`
                });
            });
        });

        // Docs sans section
        const noSectDocs = docs
            .filter(d => !d.sectionId || !sects.find(s => s.id === d.sectionId))
            .sort((a, b) => (a.order || 999) - (b.order || 999));
        noSectDocs.forEach((d, itemIdx) => {
            result.push({
                ...d,
                isSection: false,
                displayOrder: folderNum ? `${folderNum}.${itemIdx + 1}` : `${itemIdx + 1}`,
                typeLabel: this.typeLabels[d.inputType] || d.inputType,
                documentIcon: this.getDocumentIcon(d),
                isCheckbox: d.inputType === 'Checkbox',
                isFile: d.inputType === 'File',
                formattedDate: this.todayDate,
                _key: `doc-${d.name}`
            });
        });

        return result;
    }

    get hasModalParams() {
        return this.selectedDocs.some(d => d.folder === this.selectedFolderForModal);
    }

    get modalTitle() {
        if (!this.selectedFolderForModal) return '';
        const num = this.categoryNumbers[this.selectedFolderForModal];
        return num ? `${num}. ${this.selectedFolderForModal}` : this.selectedFolderForModal;
    }

    // ==================== SECTION ACTIONS ====================

    handleAddSection(e) {
        e.stopPropagation();
        this.newSectionName = '';
        this.isSectionModalOpen = true;
    }

    handleSectionNameChange(e) {
        this.newSectionName = e.target.value;
    }

    confirmAddSection() {
        const name = this.newSectionName?.trim();
        if (!name) {
            this.showToast('Erreur', 'Veuillez saisir un nom de section', 'error');
            return;
        }
        const folder = this.activeFolder;
        const existing = this.sections[folder] || [];
        const newId = 'sect_' + Date.now();
        const newSection = { id: newId, name, order: existing.length + 1 };
        this.sections = {
            ...this.sections,
            [folder]: [...existing, newSection]
        };
        this.isSectionModalOpen = false;
        this.newSectionName = '';
        this.showToast('Succès', `Section "${name}" ajoutée`, 'success');
    }

    cancelAddSection() {
        this.isSectionModalOpen = false;
        this.newSectionName = '';
    }

    handleDeleteSection(e) {
        e.stopPropagation();
        const sectId = e.currentTarget.dataset.sectionid;
        const folder = this.activeFolder;
        // Désaffecter les docs de cette section
        this.selectedDocs = this.selectedDocs.map(d => {
            if (d.sectionId === sectId) {
                const { sectionId, ...rest } = d;
                return rest;
            }
            return d;
        });
        // Supprimer la section
        this.sections = {
            ...this.sections,
            [folder]: (this.sections[folder] || []).filter(s => s.id !== sectId)
        };
        this.showToast('Info', 'Section supprimée. Les paramètres ont été déplacés hors section.', 'info');
    }

    // ==================== DRAG SECTIONS ====================

    handleSectionDragStart(e) {
        this.draggedSectionId = e.currentTarget.dataset.sectionid;
        e.dataTransfer.setData('type', 'section');
        e.dataTransfer.setData('sectionId', this.draggedSectionId);
        e.dataTransfer.effectAllowed = 'move';
    }

    handleSectionDragEnd() {
        this.draggedSectionId = null;
        this.dragOverSectionId = null;
    }

    handleSectionDragOver(e) {
        e.preventDefault();
        const targetSectionId = e.currentTarget.dataset.sectionid;
        if (targetSectionId !== this.draggedSectionId) {
            this.dragOverSectionId = targetSectionId;
        }
    }

    handleSectionDrop(e) {
        e.preventDefault();
        e.stopPropagation();
        const type = e.dataTransfer.getData('type');

        if (type === 'section') {
            // Réordonnancement de sections
            const draggedId = e.dataTransfer.getData('sectionId');
            const targetId = e.currentTarget.dataset.sectionid;
            if (draggedId === targetId) return;

            const folder = this.activeFolder;
            let sects = (this.sections[folder] || []).slice().sort((a, b) => (a.order || 0) - (b.order || 0));
            const dragIdx = sects.findIndex(s => s.id === draggedId);
            const targetIdx = sects.findIndex(s => s.id === targetId);
            if (dragIdx === -1 || targetIdx === -1) return;

            const [removed] = sects.splice(dragIdx, 1);
            sects.splice(targetIdx, 0, removed);
            sects.forEach((s, i) => { s.order = i + 1; });

            this.sections = { ...this.sections, [folder]: sects };
        } else if (type === 'param') {
            // Drop d'un paramètre sur une section
            const paramName = e.dataTransfer.getData('paramName');
            const targetSectionId = e.currentTarget.dataset.sectionid;
            this._moveParamToSection(paramName, targetSectionId === 'no-section' ? null : targetSectionId);
        }

        this.draggedSectionId = null;
        this.dragOverSectionId = null;
        this.draggedItemName = null;
    }

    // ==================== DRAG PARAMS (amélioré) ====================

    handleDragStart(e) {
        this.draggedItemName = e.currentTarget.dataset.name;
        this.draggedFromSectionId = e.currentTarget.dataset.sectionid || null;
        e.dataTransfer.setData('type', 'param');
        e.dataTransfer.setData('paramName', this.draggedItemName);
        e.dataTransfer.setData('fromSectionId', this.draggedFromSectionId || '');
        e.dataTransfer.effectAllowed = 'move';
    }

    handleDragEnd() {
        this.draggedItemName = null;
        this.draggedFromSectionId = null;
        this.dragOverSectionId = null;
    }

    handleDragOver(e) {
        e.preventDefault();
        e.stopPropagation();
        e.dataTransfer.dropEffect = 'move';
    }

    handleDrop(e) {
        e.preventDefault();
        e.stopPropagation();

        const type = e.dataTransfer.getData('type');
        if (type === 'section') return; // ignore section drops on param cards

        const draggedName = e.dataTransfer.getData('paramName');
        const fromSectionId = e.dataTransfer.getData('fromSectionId') || null;
        const targetName = e.currentTarget.dataset.name;
        const targetSectionId = e.currentTarget.dataset.sectionid || null;

        this.draggedItemName = null;
        this.draggedFromSectionId = null;

        if (draggedName === targetName) return;

        if (fromSectionId !== targetSectionId) {
            // Changement de section : affecter le param à la section cible, puis réordonner
            this._moveParamToSection(draggedName, targetSectionId === 'no-section' ? null : targetSectionId);
            return;
        }

        // Même section : simple réordonnancement
        const sectionId = targetSectionId === 'no-section' ? null : targetSectionId;
        this._reorderParamsInSection(draggedName, targetName, sectionId);
    }

    _moveParamToSection(paramName, newSectionId) {
        // Si le doc n'est pas encore dans selectedDocs (ex: standard non sélectionné),
        // on l'ajoute depuis le catalogue avant de le déplacer.
        const alreadySelected = this.selectedDocs.find(d => d.name === paramName);
        if (!alreadySelected) {
            const fromCatalog = this.catalog.find(c => c.name === paramName);
            if (fromCatalog) {
                this.selectedDocs = [...this.selectedDocs, { ...fromCatalog }];
            }
        }

        this.selectedDocs = this.selectedDocs.map(d => {
            if (d.name === paramName) {
                const updated = { ...d };
                if (newSectionId) {
                    updated.sectionId = newSectionId;
                } else {
                    delete updated.sectionId;
                }
                updated.order = 999;
                return updated;
            }
            return d;
        });
        // Recalculer les ordres dans la section cible
        this._reindexSectionParams(newSectionId);
    }

        _reindexSectionParams(sectionId) {
        const folder = this.activeFolder;
        let inSection = this.selectedDocs
            .filter(d => d.folder === folder && (sectionId ? d.sectionId === sectionId : !d.sectionId))
            .sort((a, b) => (a.order || 999) - (b.order || 999));

        inSection.forEach((d, i) => { d.order = i + 1; });

        const names = new Set(inSection.map(d => d.name));
        this.selectedDocs = this.selectedDocs.map(d => {
            if (names.has(d.name)) {
                const updated = inSection.find(x => x.name === d.name);
                return updated || d;
            }
            return d;
        });
    }

    _reorderParamsInSection(draggedName, targetName, sectionId) {
        const folder = this.activeFolder;

        // Récupérer les items de cette section (même logique que currentItems)
        const std = this.catalog.filter(i => i.folder === folder);
        const custom = this.selectedDocs.filter(d => d.folder === folder && !d.isStandard);
        let allItems = [...std, ...custom].map(item => {
            const savedDoc = this.selectedDocs.find(d => d.name === item.name);
            return { ...item, ...(savedDoc || {}), isSelected: !!savedDoc };
        });

        // Filtrer sur la section
        let folderItems = allItems
            .filter(i => sectionId ? i.sectionId === sectionId : (!i.sectionId || !this.activeFolderSections.find(s => s.id === i.sectionId)))
            .sort((a, b) => (a.order || 999) - (b.order || 999));

        const draggedIdx = folderItems.findIndex(i => i.name === draggedName);
        const targetIdx = folderItems.findIndex(i => i.name === targetName);
        if (draggedIdx === -1 || targetIdx === -1) return;

        const [removed] = folderItems.splice(draggedIdx, 1);
        folderItems.splice(targetIdx, 0, removed);
        folderItems.forEach((item, index) => { item.order = index + 1; });

        this.updateItemsWithNewOrder(folderItems);
    }

    // ==================== DRAG LEGACY (non modifié) ====================

    updateItemsWithNewOrder(folderItems) {
        const orderMap = new Map();
        folderItems.forEach(item => orderMap.set(item.name, item.order));

        this.catalog = this.catalog.map(item => {
            if (orderMap.has(item.name)) {
                return { ...item, order: orderMap.get(item.name) };
            }
            return item;
        });

        this.selectedDocs = this.selectedDocs.map(item => {
            if (orderMap.has(item.name)) {
                return { ...item, order: orderMap.get(item.name) };
            }
            return item;
        });
    }

    // ==================== ACTIONS EXISTANTES (non modifiées) ====================

    handleDeselectFolder() {
        this.activeFolder = null;
    }

    handleFolderSelect(e) {
        e.stopPropagation();
        const folderName = e.currentTarget.dataset.id;

        if (this.activeFolder === folderName) {
            this.activeFolder = null;
        } else {
            this.activeFolder = folderName;
        }

        this.isCreationMode = false;
        this.selectedDocName = null;
        this.expandedFolders[folderName] = !this.expandedFolders[folderName];
        this.expandedFolders = { ...this.expandedFolders };
    }

    handleToggleDoc(e) {
        this.isCreationMode = false;
        const name = e.currentTarget.dataset.name;

        const exists = this.selectedDocs.find(d => d.name === name);

        if (!exists) {
            const itemFromCatalog = this.catalog.find(i => i.name === name);
            if (itemFromCatalog) {
                this.selectedDocs = [...this.selectedDocs, { ...itemFromCatalog }];
            } else {
                this.selectedDocs = [...this.selectedDocs, {
                    name: name,
                    folder: this.activeFolder,
                    inputType: 'File',
                    fileType: '.pdf',
                    isStandard: false,
                    order: 999
                }];
            }
        }

        this.selectedDocName = name;
    }

    handleAddNewClick() {
        this.isCreationMode = true;
        this.selectedDocName = null;
        this.tempDoc = {
            name: '',
            description: '',
            folder: this.activeFolder,
            inputType: 'File',
            fileType: '.pdf',
            isStandard: false
        };
    }

    handleNameChange(e) {
        this.tempDoc = { ...this.tempDoc, name: e.target.value };
    }

    handleDescriptionChange(e) {
        const val = e.target.value;
        e.target.style.height = 'auto';
        e.target.style.height = (e.target.scrollHeight) + 'px';

        if (this.isCreationMode) {
            this.tempDoc = { ...this.tempDoc, description: val };
        } else {
            this.selectedDocs = this.selectedDocs.map(d => {
                if (d.name === this.selectedDocName) {
                    return { ...d, description: val };
                }
                return d;
            });
        }
    }

    handlePropertyChange(e) {
        const field = e.currentTarget.dataset.field;
        const val = e.currentTarget.dataset.value;

        if (this.isCreationMode) {
            let updated = { ...this.tempDoc, [field]: val };
            if (field === 'inputType') {
                if (val !== 'File') {
                    updated.fileType = '';
                } else if (!updated.fileType) {
                    updated.fileType = '.pdf';
                }
            }
            this.tempDoc = updated;
        } else {
            this.selectedDocs = this.selectedDocs.map(d => {
                if (d.name === this.selectedDocName) {
                    let updated = { ...d, [field]: val };
                    if (field === 'inputType') {
                        if (val !== 'File') {
                            updated.fileType = '';
                        } else if (!updated.fileType) {
                            updated.fileType = '.pdf';
                        }
                    }
                    return updated;
                }
                return d;
            });
        }
    }

    async handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        if (uploadedFiles && uploadedFiles.length > 0) {
            const file = uploadedFiles[0];
            try {
                const publicUrl = await createPublicLink({ contentDocumentId: file.documentId });
                const templateId = file.documentId;
                const templateName = file.name;
                const templateUrl = publicUrl;

                if (this.isCreationMode) {
                    this.tempDoc = { ...this.tempDoc, templateId, templateName, templateUrl };
                } else {
                    this.selectedDocs = this.selectedDocs.map(d => {
                        if (d.name === this.selectedDocName) {
                            return { ...d, templateId, templateName, templateUrl };
                        }
                        return d;
                    });
                }
                this.showToast('Succès', 'Le modèle a été chargé et rendu accessible', 'success');
            } catch (error) {
                console.error('Erreur createPublicLink:', error);
                this.showToast('Erreur', 'Impossible de générer le lien d\'accès au modèle', 'error');
            }
        }
    }

    handleRemoveTemplate() {
        if (this.isCreationMode) {
            this.tempDoc = { ...this.tempDoc, templateId: null, templateName: null };
        } else {
            this.selectedDocs = this.selectedDocs.map(d => {
                if (d.name === this.selectedDocName) {
                    return { ...d, templateId: null, templateName: null };
                }
                return d;
            });
        }
        this.showToast('Succès', 'Modèle supprimé', 'success');
    }

    handlePreviewTemplate() {
        const doc = this.selectedDocForDetail;
        if (doc && doc.templateId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__namedPage',
                attributes: { pageName: 'filePreview' },
                state: { selectedRecordId: doc.templateId }
            });
        }
    }

    addCustomParam() {
        const name = this.tempDoc.name?.trim();
        if (!name) {
            this.showToast('Erreur', 'Veuillez saisir un nom pour le document', 'error');
            return;
        }

        const isDuplicate = this.selectedDocs.some(d => d.name.toLowerCase() === name.toLowerCase()) ||
            this.catalog.some(c => c.name.toLowerCase() === name.toLowerCase());

        if (isDuplicate) {
            this.showToast('Attention', 'Ce paramètre existe déjà (Standard ou déjà ajouté)', 'warning');
            return;
        }

        const maxOrder = Math.max(0, ...this.currentItems.map(i => i.order || 0));
        const newDoc = {
            ...this.tempDoc,
            name: name,
            order: maxOrder + 1
        };

        this.selectedDocs = [...this.selectedDocs, newDoc];
        this.isCreationMode = false;
        this.selectedDocName = name;
        this.showToast('Succès', `"${name}" a été ajouté avec succès`, 'success');
    }

    handleRemove() {
        this.selectedDocs = this.selectedDocs.filter(d => d.name !== this.selectedDocName);
        this.selectedDocName = null;
    }

    async handleSave() {
        try {
            this.isLoaded = false;
            const payload = JSON.stringify({ docs: this.selectedDocs, sections: this.sections });
            await saveConfig({ recordId: this.recordId, jsonConfig: payload });
            this.isConfigMode = false;
            this.isLoaded = true;
            this.showToast('Succès', 'Configuration enregistrée', 'success');
        } catch (e) {
            this.showToast('Erreur', 'Sauvegarde échouée', 'error');
            this.isLoaded = true;
        }
    }

    toggleMode() {
        if (!this.isConfigMode) {
            this.backupSelectedDocs = JSON.parse(JSON.stringify(this.selectedDocs));
            this.backupSections = JSON.parse(JSON.stringify(this.sections));
        } else {
            this.selectedDocs = JSON.parse(JSON.stringify(this.backupSelectedDocs));
            this.sections = JSON.parse(JSON.stringify(this.backupSections));
        }

        this.isConfigMode = !this.isConfigMode;
        this.isCreationMode = false;
        this.selectedDocName = null;
    }

    closeSidebar() {
        this.selectedDocName = null;
        this.isCreationMode = false;
    }

    openFolderModal(e) {
        this.selectedFolderForModal = e.currentTarget.dataset.id;
        this.isModalOpen = true;
    }

    closeFolderModal() {
        this.isModalOpen = false;
        this.selectedFolderForModal = '';
    }

    // ==================== SOUS-CHAMPS (String type) ====================

    handleNewSubFieldLabelChange(e) {
        this.newSubFieldLabel = e.target.value;
    }

    handleNewSubFieldTypeSelect(e) {
        this.newSubFieldType = e.currentTarget.dataset.value;
    }

    handleAddSubField() {
        const label = this.newSubFieldLabel?.trim();
        if (!label) {
            this.showToast('Erreur', 'Veuillez saisir un libellé pour le champ', 'error');
            return;
        }
        const newField = {
            id: 'sf_' + Date.now(),
            label,
            fieldType: this.newSubFieldType
        };

        if (this.isCreationMode) {
            const existing = this.tempDoc.subFields || [];
            this.tempDoc = { ...this.tempDoc, subFields: [...existing, newField] };
        } else {
            this.selectedDocs = this.selectedDocs.map(d => {
                if (d.name === this.selectedDocName) {
                    const existing = d.subFields || [];
                    return { ...d, subFields: [...existing, newField] };
                }
                return d;
            });
        }
        this.newSubFieldLabel = '';
        this.newSubFieldType  = 'text';
    }

    handleRemoveSubField(e) {
        const sfId = e.currentTarget.dataset.sfid;

        if (this.isCreationMode) {
            this.tempDoc = {
                ...this.tempDoc,
                subFields: (this.tempDoc.subFields || []).filter(f => f.id !== sfId)
            };
        } else {
            this.selectedDocs = this.selectedDocs.map(d => {
                if (d.name === this.selectedDocName) {
                    return { ...d, subFields: (d.subFields || []).filter(f => f.id !== sfId) };
                }
                return d;
            });
        }
    }

    handleMoveSubFieldUp(e) {
        const sfId = e.currentTarget.dataset.sfid;
        this._reorderSubField(sfId, -1);
    }

    handleMoveSubFieldDown(e) {
        const sfId = e.currentTarget.dataset.sfid;
        this._reorderSubField(sfId, 1);
    }

    _reorderSubField(sfId, direction) {
        const reorder = (fields) => {
            const arr = [...fields];
            const idx = arr.findIndex(f => f.id === sfId);
            if (idx === -1) return arr;
            const newIdx = idx + direction;
            if (newIdx < 0 || newIdx >= arr.length) return arr;
            [arr[idx], arr[newIdx]] = [arr[newIdx], arr[idx]];
            return arr;
        };

        if (this.isCreationMode) {
            this.tempDoc = { ...this.tempDoc, subFields: reorder(this.tempDoc.subFields || []) };
        } else {
            this.selectedDocs = this.selectedDocs.map(d => {
                if (d.name === this.selectedDocName) {
                    return { ...d, subFields: reorder(d.subFields || []) };
                }
                return d;
            });
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    getDocumentIcon(doc) {
        if (doc.inputType === 'String') return 'utility:text_template';
        if (doc.inputType === 'Checkbox') return 'utility:check';
        if (doc.inputType === 'File') {
            switch (doc.fileType) {
                case '.pdf': return 'doctype:pdf';
                case '.xlsx': return 'doctype:excel';
                case '.csv': return 'doctype:csv';
                default: return 'doctype:pdf';
            }
        }
        return 'doctype:pdf';
    }

    getDocumentIconColor(doc) {
        if (doc.inputType === 'String') return '#3b82f6';
        if (doc.inputType === 'Checkbox') return '#10b981';
        if (doc.inputType === 'File') return '#ef4444';
        return '#ef4444';
    }
}