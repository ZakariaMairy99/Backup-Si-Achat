import { LightningElement, api, track } from 'lwc';
import getRelatedRecords from '@salesforce/apex/DynamicRelatedListController.getRelatedRecords';
import getObjectFieldOptions from '@salesforce/apex/DynamicRelatedListController.getObjectFieldOptions';
import getParentReferenceField from '@salesforce/apex/DynamicRelatedListController.getParentReferenceField';

export default class DynamicRelatedList extends LightningElement {
    _objectName;
    _listLabel;
    _recordId;
    _objectApiName;

    @track columns = [];
    @track tableData = [];
    @track sortBy;
    @track sortDirection = 'ASC';
    @track errorMessage = '';
    @track isLoading = false;
    @track availableFieldOptions = [];
    @track selectedFieldDraft = [];
    @track isSettingsOpen = false;

    rawRecords = [];
    selectedFieldApiNames = [];
    referenceFieldApiNames = new Set();
    parentFieldApiName;
    isComponentConnected = false;
    loadScheduled = false;
    initScheduled = false;

    @api
    get objectName() {
        return this._objectName;
    }
    set objectName(value) {
        this._objectName = value ? value.trim() : value;
        this.queueInitialization();
    }

    @api
    get listLabel() {
        return this._listLabel;
    }
    set listLabel(value) {
        this._listLabel = value;
    }

    @api
    get objectApiName() {
        return this._objectApiName;
    }
    set objectApiName(value) {
        this._objectApiName = value;
        this.queueInitialization();
    }

    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        this.scheduleLoad();
    }

    connectedCallback() {
        this.isComponentConnected = true;
        this.queueInitialization();
    }

    get cardTitle() {
        return this.listLabel || `Liste liée ${this.objectName || ''}`.trim();
    }
    get titleIconName() { return 'standard:record'; }
    get hasData() { return this.tableData && this.tableData.length > 0; }
    get hasError() { return !this.isLoading && !!this.errorMessage; }
    get showEmptyState() { return !this.isLoading && !this.hasData && !this.hasError; }
    get canOpenSettings() { return !!this.objectName && this.availableFieldOptions.length > 0; }
    get isSaveDisabled() { return !this.selectedFieldDraft || this.selectedFieldDraft.length === 0; }

    get fieldApiNames() {
        if (!this.columns || this.columns.length === 0) return undefined;

        const fieldSet = new Set();
        this.columns.forEach(col => {
            if (col?.fieldName) {
                fieldSet.add(col.fieldName);
            }

            const displayFieldName = this.getDisplayFieldNameFromFieldApi(col.fieldName);
            if (displayFieldName && displayFieldName !== col?.fieldName) {
                fieldSet.add(displayFieldName);
            }
        });

        return Array.from(fieldSet);
    }

    get orderByClause() {
        return this.sortBy ? `${this.sortBy} ${this.sortDirection}` : 'CreatedDate DESC';
    }

    get canLoadData() {
        return !!this.objectName && Array.isArray(this.fieldApiNames) && this.fieldApiNames.length > 0 && this.canResolveParentFilter;
    }

    get canResolveParentFilter() {
        if (!this.recordId) {
            return true;
        }

        if (!this.objectApiName) {
            return false;
        }

        return !!this.parentFieldApiName;
    }

    get storageKey() {
        return `dynamicRelatedList:${this.objectName || 'unknown'}:${this.objectApiName || 'global'}`;
    }

    queueInitialization() {
        if (!this.isComponentConnected || this.initScheduled) {
            return;
        }

        this.initScheduled = true;
        Promise.resolve().then(async () => {
            this.initScheduled = false;
            await this.initializeComponent();
        });
    }

    async initializeComponent() {
        this.clearGridData();

        if (!this.objectName) {
            this.errorMessage = 'Veuillez renseigner le nom API de l\'objet.';
            return;
        }

        this.errorMessage = '';
        this.isLoading = true;

        try {
            await Promise.all([
                this.loadAvailableFields(),
                this.resolveParentReferenceField()
            ]);

            this.initializeSelectedFields();
            this.buildColumnsFromSelection();
            this.scheduleLoad();
        } catch (error) {
            this.errorMessage = this.extractErrorMessage(error);
        } finally {
            this.isLoading = false;
        }
    }

    scheduleLoad() {
        if (!this.isComponentConnected || this.loadScheduled) {
            return;
        }

        this.loadScheduled = true;
        Promise.resolve().then(() => {
            this.loadScheduled = false;
            this.loadData();
        });
    }

    async loadData() {
        if (!this.canLoadData) {
            this.clearGridData();
            if (!this.errorMessage) {
                this.errorMessage = this.recordId
                    ? 'Aucun champ parent de relation trouvé entre l\'objet courant et l\'objet enfant.'
                    : 'Veuillez sélectionner au moins un champ à afficher.';
            }
            return;
        }

        this.isLoading = true;
        this.errorMessage = '';

        try {
            const data = await getRelatedRecords({
                recordId: this.recordId,
                sObjectName: this.objectName,
                parentField: this.parentFieldApiName,
                fieldNames: this.fieldApiNames,
                orderBy: this.orderByClause
            });

            this.rawRecords = Array.isArray(data) ? data : [];
            this.processData();
        } catch (error) {
            console.error('Erreur lors de la récupération des données:', error);
            this.clearGridData();
            this.errorMessage = this.extractErrorMessage(error);
        } finally {
            this.isLoading = false;
        }
    }

    processData() {
        if (!this.rawRecords || !this.columns) {
            this.tableData = [];
            return;
        }

        this.tableData = this.rawRecords.map(record => {
            return {
                Id: record.Id,
                fields: this.columns.map((col, index) => {
                    const rawValue = this.getFieldValue(record, col.fieldName);
                    const displayValue = this.resolveDisplayValue(record, col.fieldName, rawValue);
                    const linkRecordId = this.resolveLinkRecordId(record, col, rawValue, index);
                    const isLink = !!linkRecordId;

                    return {
                        key: record.Id + col.fieldName,
                        value: displayValue,
                        isLink,
                        url: isLink ? `/${linkRecordId}` : null
                    };
                })
            };
        });
    }

    resolveDisplayValue(record, fieldName, rawValue) {
        const displayFieldName = this.getDisplayFieldNameFromFieldApi(fieldName);
        if (displayFieldName && displayFieldName !== fieldName) {
            const relatedDisplayValue = this.getFieldValue(record, displayFieldName);
            if (relatedDisplayValue !== null && relatedDisplayValue !== undefined && relatedDisplayValue !== '') {
                return relatedDisplayValue;
            }
        }

        return rawValue;
    }

    getDisplayFieldNameFromFieldApi(fieldName) {
        if (!fieldName) {
            return null;
        }

        if (!this.isReferenceField(fieldName)) {
            return fieldName;
        }

        if (fieldName.endsWith('__c') && !fieldName.includes('.')) {
            return `${fieldName.replace(/__c$/, '__r')}.Name`;
        }

        if (fieldName !== 'Id' && fieldName.endsWith('Id') && !fieldName.includes('.')) {
            return `${fieldName.slice(0, -2)}.Name`;
        }

        return fieldName;
    }

    getFieldValue(record, fieldName) {
        if (!record || !fieldName) {
            return null;
        }

        if (!fieldName.includes('.')) {
            return record[fieldName];
        }

        return fieldName.split('.').reduce((acc, part) => (acc ? acc[part] : null), record);
    }

    resolveLinkRecordId(record, column, cellValue, index) {
        if (!record || !column) {
            return null;
        }

        const isDefaultNameLink = index === 0 && column.fieldName === 'Name' && this.isSalesforceId(record.Id);
        if (isDefaultNameLink) {
            return record.Id;
        }

        const canAutoLinkIdField = column.fieldName === 'Id' || this.isReferenceField(column.fieldName);
        if (canAutoLinkIdField && this.isSalesforceId(cellValue)) {
            return cellValue;
        }

        return null;
    }

    isSalesforceId(value) {
        return typeof value === 'string' && /^[a-zA-Z0-9]{15}(?:[a-zA-Z0-9]{3})?$/.test(value);
    }

    openSettingsModal() {
        if (!this.canOpenSettings) {
            return;
        }

        this.selectedFieldDraft = [...this.selectedFieldApiNames];
        this.isSettingsOpen = true;
    }

    closeSettingsModal() {
        this.isSettingsOpen = false;
    }

    handleFieldSelectionChange(event) {
        this.selectedFieldDraft = event.detail.value || [];
    }

    handleSaveFieldSelection() {
        if (!this.selectedFieldDraft || this.selectedFieldDraft.length === 0) {
            return;
        }

        this.selectedFieldApiNames = [...this.selectedFieldDraft];
        this.persistSelectedFields();
        this.buildColumnsFromSelection();
        this.isSettingsOpen = false;
        this.scheduleLoad();
    }

    async loadAvailableFields() {
        const data = await getObjectFieldOptions({ sObjectName: this.objectName });
        this.availableFieldOptions = Array.isArray(data) ? data : [];
        this.referenceFieldApiNames = new Set(
            this.availableFieldOptions
                .filter(option => option?.isReference === true && option?.value)
                .map(option => option.value)
        );
    }

    isReferenceField(fieldName) {
        return !!fieldName && this.referenceFieldApiNames.has(fieldName);
    }

    async resolveParentReferenceField() {
        if (!this.recordId || !this.objectApiName) {
            this.parentFieldApiName = null;
            return;
        }

        this.parentFieldApiName = await getParentReferenceField({
            childObjectApiName: this.objectName,
            parentObjectApiName: this.objectApiName,
            recordId: this.recordId
        });
    }

    initializeSelectedFields() {
        const persisted = this.readPersistedSelectedFields();
        const allowedValues = new Set(this.availableFieldOptions.map(option => option.value));

        const persistedValid = persisted.filter(value => allowedValues.has(value));
        if (persistedValid.length > 0) {
            this.selectedFieldApiNames = persistedValid;
            return;
        }

        const defaults = [];
        if (allowedValues.has('Name')) {
            defaults.push('Name');
        }

        for (const option of this.availableFieldOptions) {
            if (defaults.length >= 6) {
                break;
            }

            if (option.value !== 'Name') {
                defaults.push(option.value);
            }
        }

        this.selectedFieldApiNames = defaults;
    }

    buildColumnsFromSelection() {
        const optionByValue = new Map(this.availableFieldOptions.map(option => [option.value, option.label]));
        this.columns = this.selectedFieldApiNames.map(fieldApiName => {
            const optionLabel = optionByValue.get(fieldApiName) || fieldApiName;
            return {
                label: this.toColumnLabel(optionLabel, fieldApiName),
                fieldName: fieldApiName
            };
        });

        if (!this.columns.find(col => col.fieldName === this.sortBy)) {
            this.sortBy = null;
            this.sortDirection = 'ASC';
        }
    }

    toColumnLabel(optionLabel, fieldApiName) {
        const suffix = ` (${fieldApiName})`;
        if (optionLabel && optionLabel.endsWith(suffix)) {
            return optionLabel.slice(0, optionLabel.length - suffix.length);
        }

        return optionLabel || fieldApiName;
    }

    persistSelectedFields() {
        try {
            window.localStorage.setItem(this.storageKey, JSON.stringify(this.selectedFieldApiNames));
        } catch (e) {
            // no-op
        }
    }

    readPersistedSelectedFields() {
        try {
            const raw = window.localStorage.getItem(this.storageKey);
            if (!raw) {
                return [];
            }

            const parsed = JSON.parse(raw);
            return Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            return [];
        }
    }

    clearGridData() {
        this.tableData = [];
        this.rawRecords = [];
    }

    handleSort(event) {
        const fieldName = event.currentTarget.dataset.field;
        const isSameField = this.sortBy === fieldName;
        
        this.sortBy = fieldName;
        this.sortDirection = isSameField && this.sortDirection === 'ASC' ? 'DESC' : 'ASC';
        this.loadData();
    }

    get processedColumns() {
        return this.columns.map(col => ({
            ...col,
            isSorted: this.sortBy === col.fieldName,
            sortIconName: this.sortBy === col.fieldName ? (this.sortDirection === 'ASC' ? 'utility:arrowup' : 'utility:arrowdown') : '',
            headerClass: this.sortBy === col.fieldName ? 'sorted-header' : ''
        }));
    }

    extractErrorMessage(error) {
        if (error?.body?.message) {
            return error.body.message;
        }

        if (Array.isArray(error?.body) && error.body.length > 0) {
            return error.body.map(item => item.message).join(', ');
        }

        return 'Une erreur est survenue lors du chargement des données.';
    }
}