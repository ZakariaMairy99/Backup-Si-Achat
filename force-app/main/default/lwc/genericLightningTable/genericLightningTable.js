import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';

import getTableData from '@salesforce/apex/GenericLightningTableController.getTableData';
import getTableDataWithExtras from '@salesforce/apex/GenericLightningTableController.getTableDataWithExtras';
import deleteRecord from '@salesforce/apex/GenericLightningTableController.deleteRecord';


import { getRecord } from 'lightning/uiRecordApi';

export default class GenericLightningTable extends NavigationMixin(LightningElement) {
    @api recordId;

    @api title = 'Récapitulatif des lignes';
    @api subtitle = 'Gestion et suivi des articles';
    @api iconName = 'standard:orders';

    @api sObjectApiName;
    @api fieldSetName;
    @api parentRecordId;
    @api parentFieldName;
    @api limitSize = 200;

    @api isLocked = false;
    @api isLocked2 = false;
    @api techLocked = false;
    @api entityId;
    @api poCurrencyCode;
    @api poCurrencyLabel;


    @api productField = 'ProductName__c';
    @api photoField = 'Product__r.Photo_URL__c';
    @api subTitleField = 'Ic__c';
    @api qtyField = 'Quantity__c';
    @api familyField = 'PurchaseFamily__c';
    @api budgetField = 'Budget__c';
    @api budgetIdField = 'Budget__c';

    @api parentStatusFieldApiName = 'PurchaseOrder__c.Status__c';
    @api editableStatuses = 'En cours de création,BC En cours de création';

    @track columns = [];
    @track uiRows = [];
    _allUiRows = [];

    @track searchTerm = '';
    @track isLoading = true;

    @track isModalOpen = false;
    @track modalRow = null;

    @track parentStatusValue = '';

    wiredResult;

    @track photosEnabled = true;
    _fallbackTried = false;
    

    get effectiveParentId() {
        return this.parentRecordId || this.recordId;
    }

    get statusFields() {
        return this.parentStatusFieldApiName ? [this.parentStatusFieldApiName] : [];
    }

    @wire(getRecord, { recordId: '$effectiveParentId', optionalFields: '$statusFields' })
    wiredParent({ data }) {
        if (data) {
            this.parentStatusValue = this.getUiApiFieldValue(data, this.parentStatusFieldApiName) || '';
        }
    }

    get extraFieldPaths() {
        const extras = [];
        if (this.photoField) extras.push(this.photoField);
        return extras;
    }

    @wire(getTableDataWithExtras, {
        childObjectApiName: '$sObjectApiName',
        fieldSetName: '$fieldSetName',
        parentRecordId: '$effectiveParentId',
        parentFieldApiName: '$parentFieldName',
        limitSize: '$limitSize',
        extraFieldPaths: '$extraFieldPaths'
    })
    async wiredTable(result) {
        this.wiredResult = result;
        const { data, error } = result;

        this.isLoading = true;

        if (data) {
            this._fallbackTried = false;
            this.photosEnabled = true;

            const rawCols = data.columns || [];
            const rawRows = data.rows || [];

            this.columns = this.decorateColumns(rawCols);
            this._allUiRows = this.buildUiRows(rawRows, this.columns);
            this.applyFilter();

            this.isLoading = false;
            return;
        }

        if (error) {
            if (!this._fallbackTried) {
                this._fallbackTried = true;
                this.photosEnabled = false;
                await this.loadWithoutExtras();
                return;
            }

            this.columns = [];
            this._allUiRows = [];
            this.uiRows = [];
            this.showToast('Erreur', this.reduceError(error), 'error');
        }

        this.isLoading = false;
    }

    async loadWithoutExtras() {
        try {
            const data = await getTableData({
                childObjectApiName: this.sObjectApiName,
                fieldSetName: this.fieldSetName,
                parentRecordId: this.effectiveParentId,
                parentFieldApiName: this.parentFieldName,
                limitSize: this.limitSize
            });

            const rawCols = data?.columns || [];
            const rawRows = data?.rows || [];

            this.columns = this.decorateColumns(rawCols);
            this._allUiRows = this.buildUiRows(rawRows, this.columns);
            this.applyFilter();
        } catch (e) {
            this.columns = [];
            this._allUiRows = [];
            this.uiRows = [];
            this.showToast('Erreur', this.reduceError(e), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async reloadData() {
        if (this.photosEnabled && this.wiredResult) {
            try {
                await refreshApex(this.wiredResult);
                return;
            } catch (e) {
                this.photosEnabled = false;
            }
        }
        await this.loadWithoutExtras();
    }

    _linesAddedHandler;
    connectedCallback() {
        this._linesAddedHandler = () => this.reloadData();
        window.addEventListener('linesAdded', this._linesAddedHandler);
    }

    disconnectedCallback() {
        if (this._linesAddedHandler) {
            window.removeEventListener('linesAdded', this._linesAddedHandler);
        }
    }

    get editableStatusList() {
        return (this.editableStatuses || '')
            .split(',')
            .map((s) => s.trim())
            .filter(Boolean);
    }

    get isEditable() {
        if (!this.parentStatusFieldApiName) return true;
        if (!this.parentStatusValue) return true;
        return this.editableStatusList.includes(this.parentStatusValue);
    }

    get isNotEditable() {
        return !this.isEditable || !!this.techLocked || !!this.isLocked || !!this.isLocked2;
    }

    get hasLines() {
        return Array.isArray(this.uiRows) && this.uiRows.length > 0;
    }

    get filteredLines() {
        return this.uiRows;
    }

    get tableStyle() {
        const count = (this.columns || []).length;
        const base = 900;
        const perCol = 140;
        const min = Math.max(1400, base + count * perCol);
        return `min-width:${min}px;`;
    }

    decorateColumns(cols) {
        return (cols || []).map((c) => {
            const token = this.getColumnToken(c);
            return { ...c, _token: token, thClass: `th-${token}` };
        });
    }

    normalizeLabel(s) {
        return (s || '')
            .toString()
            .toUpperCase()
            .normalize('NFD')
            .replace(/[\u0300-\u036f]/g, '')
            .replace(/\s+/g, ' ')
            .trim();
    }

    getColumnToken(col) {
        const label = this.normalizeLabel(col?.label);
        if (label === 'IC') return 'ic';
        if (label.includes('LIBEL') || label.includes('PRODUIT')) return 'product';
        if (label.includes('PU') || label.includes('PRIX')) return 'money';
        if (label.includes('QTE') || label.includes('QUANT')) return 'qty';
        if (label === 'UM') return 'um';
        if (label.includes('MONTANT') || label === 'TVA' || label === 'TTC') return 'money';
        if (label.includes('FAMILLE')) return 'family';
        if (label.includes('CENTRE')) return 'costcenter';
        if (label.includes('FOURNISSEUR')) return 'supplier';
        if (label.includes('BUDGET')) return 'budget';
        return 'text';
    }

    isSameField(key, configuredApi) {
        if (!configuredApi || !key) return false;
        if (key === configuredApi) return true;

        if (configuredApi.endsWith('__c')) {
            const nameKey = configuredApi.replace(/__c$/i, '__r_Name');
            if (key === nameKey) return true;
        }

        if (configuredApi.endsWith('Id')) {
            const nameKey = configuredApi.replace(/Id$/i, '_Name');
            if (key === nameKey) return true;
        }
        return false;
    }

    buildUiRows(rawRows, cols) {
        return (rawRows || []).map((r) => {
            const budgetNameKey = (this.budgetField || '').endsWith('__c')
                ? this.budgetField.replace(/__c$/i, '__r_Name')
                : null;

            const hasBudget =
                !!this.getFieldValue(r, this.budgetIdField) ||
                !!this.getFieldValue(r, this.budgetField) ||
                (!!budgetNameKey && !!this.getFieldValue(r, budgetNameKey));

            const cells = (cols || []).map((c) => {
                const key = c.fieldName;
                const value = this.formatCellValue(c, r);

                const isProduct = this.isSameField(key, this.productField) || c._token === 'product';
                const isQty = this.isSameField(key, this.qtyField) || c._token === 'qty';
                const isFamily = this.isSameField(key, this.familyField) || c._token === 'family';
                const isBudgetCol = this.isSameField(key, this.budgetField) || c._token === 'budget';

                let align = 'left';
                const t = (c?.type || 'text').toLowerCase();
                if (t === 'currency' || t === 'number' || t === 'percent') align = 'left';
                if (isQty) align = 'center';

                const token = c._token || 'text';
                const tdClass =
                    `cell col-${token}` +
                    (align === 'right' ? ' slds-text-align_right' : '') +
                    (align === 'center' ? ' slds-text-align_center' : '');

                let photoUrl = null;
                if (isProduct && this.photosEnabled) {
                    const raw = this.getFieldValue(r, this.photoField);
                    photoUrl = this.normalizeUrl(raw);
                }

                return {
                    key,
                    label: c.label,
                    value,
                    tdClass,
                    isProduct,
                    isQty,
                    isFamily,
                    isBudgetOk: isBudgetCol && hasBudget,
                    isBudgetMissing: isBudgetCol && !hasBudget,
                    isText: !isProduct && !isQty && !isFamily && !isBudgetCol,
                    photoUrl,
                    sub: isProduct ? (this.safeString(this.getFieldValue(r, this.subTitleField)) || '') : ''
                };
            });

            const searchBlob = (cells || [])
                .map((c) => (c.value ?? '').toString())
                .join(' ')
                .toLowerCase();

            return { ...r, _cells: cells, _searchBlob: searchBlob };
        });
    }

    _searchTmr;
    handleSearch(event) {
        this.searchTerm = (event.target.value || '').toLowerCase();
        window.clearTimeout(this._searchTmr);
        this._searchTmr = window.setTimeout(() => this.applyFilter(), 120);
    }

    applyFilter() {
        const k = (this.searchTerm || '').trim();
        if (!k) {
            this.uiRows = [...this._allUiRows];
            return;
        }
        this.uiRows = this._allUiRows.filter((r) => (r._searchBlob || '').includes(k));
    }

    handleViewLine(event) {
        const id = event.currentTarget.dataset.id;
        const row = this._allUiRows.find((x) => x.Id === id);
        if (!row) return;

        this.modalRow = row;
        this.isModalOpen = true;
    }

    closeModal() {
        this.isModalOpen = false;
        this.modalRow = null;
    }

    handleOverlayClick() {
        this.closeModal();
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    handleEditLine(event) {
        if (this.isNotEditable) return;

        const id = event.currentTarget.dataset.id;
        if (!id) return;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: id, actionName: 'edit' }
        });
    }

    async handleDeleteLine(event) {
        if (this.isNotEditable) return;

        const id = event.currentTarget.dataset.id;
        if (!id) return;

        if (!confirm('Supprimer cette ligne ?')) return;

        try {
            this.isLoading = true;
            await deleteRecord({ objectApiName: this.sObjectApiName, recordId: id });
            this.showToast('Succès', 'Ligne supprimée', 'success');
            await this.reloadData();
        } catch (e) {
            this.showToast('Erreur', this.reduceError(e), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    get modalPhoto() {
        if (!this.modalRow) return null;
        const prodCell = (this.modalRow._cells || []).find((c) => c.isProduct);
        return prodCell?.photoUrl || null;
    }

    get modalTitle() {
        if (!this.modalRow) return '';
        const prodCell = (this.modalRow._cells || []).find((c) => c.isProduct);
        return prodCell?.value || '';
    }

    get modalSub() {
        if (!this.modalRow) return '';
        const prodCell = (this.modalRow._cells || []).find((c) => c.isProduct);
        return prodCell?.sub || '';
    }

    get modalFields() {
        if (!this.modalRow) return [];
        return (this.modalRow._cells || [])
            .filter((c) => !c.isProduct)
            .map((c) => ({ key: c.key, label: c.label, value: c.value }))
            .filter((x) => !!x.value)
            .slice(0, 10);
    }

    formatCellValue(col, row) {
        const field = col?.fieldName;
        if (!field) return '';

        let v = this.getFieldValue(row, field);
        if (v === null || v === undefined) return '';

        const t = (col?.type || 'text').toLowerCase();

        try {
            if (t === 'boolean') return v ? '✓' : '';

            if (t === 'date' || t === 'datetime') {
                const d = new Date(v);
                return isNaN(d.getTime()) ? String(v) : d.toLocaleDateString();
            }

            if (t === 'currency') {
                const code = row.CurrencyIsoCode;
                const num = typeof v === 'number' ? v : Number(v);
                if (!isNaN(num) && code) {
                    return new Intl.NumberFormat(undefined, { style: 'currency', currency: code }).format(num);
                }
                return String(v);
            }

            if (t === 'number' || t === 'percent') {
                const num = typeof v === 'number' ? v : Number(v);
                return isNaN(num) ? String(v) : new Intl.NumberFormat().format(num);
            }

            return String(v);
        } catch (e) {
            return String(v);
        }
    }

    getFieldValue(obj, fieldOrPath) {
        if (!obj || !fieldOrPath) return null;

        if (obj[fieldOrPath] !== undefined) return obj[fieldOrPath];

        if (fieldOrPath.includes('.')) {
            const flat = fieldOrPath.replace(/\./g, '_');
            if (obj[flat] !== undefined) return obj[flat];

            return fieldOrPath
                .split('.')
                .reduce((acc, key) => (acc && acc[key] !== undefined ? acc[key] : null), obj);
        }

        return null;
    }

    getUiApiFieldValue(record, apiName) {
        if (!record || !apiName) return null;
        const field = apiName.includes('.') ? apiName.split('.').pop() : apiName;
        return record?.fields?.[field]?.value ?? null;
    }

    normalizeUrl(url) {
        if (!url) return null;
        const s = String(url).trim();
        if (!s) return null;

        if (s.startsWith('http://') || s.startsWith('https://')) return s;
        if (s.startsWith('//')) return `${window.location.protocol}${s}`;
        if (s.startsWith('/')) return `${window.location.origin}${s}`;
        return s;
    }

    safeString(v) {
        if (v === null || v === undefined) return '';
        return String(v);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    reduceError(e) {
        return e?.body?.message || e?.message || 'Une erreur inconnue est survenue';
    }
}