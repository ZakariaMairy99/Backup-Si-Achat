import { LightningElement, api, track } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import serializeAll from '@salesforce/apex/AOUploadMtdFileJsonSerializer.serializeAll';

export default class AoFileTypePicker extends LightningElement {
    @api selectedJson = '';

    @track options = [];
    @track loading = false;
    @track error;
    @track groups = [];
    @track customEntries = [];
    searchTerm = '';

    newCustomLabel = '';
    newCustomDocType = '';

    mapDocTypeCode(label) {
        const val = (label || '').toLowerCase();
        if (val.includes('administratif')) return 'A';
        if (val.includes('technique')) return 'T';
        if (val.includes('financier')) return 'F';
        return 'A';
    }

    normalizeDocType(label) {
        const docTypeLabel = label || 'Dossier Administratif';
        const docTypeCode = this.mapDocTypeCode(docTypeLabel);
        return { docTypeLabel, docTypeCode };
    }

    connectedCallback() {
        this.loadOptions();
    }

    // Doc type picklist for custom entries (derive from data, fallback to known three)
    get docTypeOptions(){
        const set = new Set();
        (this.options || []).forEach(o => { if (o.docTypeLabel) set.add(o.docTypeLabel); });
        (this.customEntries || []).forEach(o => { if (o.docTypeLabel) set.add(o.docTypeLabel); });
        if (set.size === 0) {
            ['Dossier Administratif','Dossier Technique','Dossier Financier'].forEach(t => set.add(t));
        }
        return Array.from(set).sort().map(v => ({ label: v, value: v }));
    }

    handleNewCustomLabel(e){ this.newCustomLabel = e.target.value; }
    handleNewCustomDocType(e){ this.newCustomDocType = (e && e.detail && e.detail.value) || ''; }

    addCustomEntry(){
        if(!this.newCustomLabel.trim()) return;
        const id = 'custom_' + Date.now();
        const chosen = this.newCustomDocType || (this.docTypeOptions[0] && this.docTypeOptions[0].value) || 'Dossier Administratif';
        const { docTypeLabel, docTypeCode } = this.normalizeDocType(chosen);
        const item = { 
            label: this.newCustomLabel, 
            value: id, 
            docTypeLabel,
            docTypeCode,
            checked: true, 
            custom: true 
        };

        this.customEntries = [...this.customEntries, item];
        this._processMetadata([...this.options, ...this.customEntries]);

        this.newCustomLabel = '';
        this.newCustomDocType = '';
    }

    handleRemoveCustom(e){
        e.stopPropagation();
        const value = e.currentTarget.dataset.value;
        this.customEntries = this.customEntries.filter(c => c.value !== value);
        this._processMetadata([...this.options, ...this.customEntries]);
    }

    loadOptions() {
        this.loading = true;
        serializeAll()
            .then(result => {
                let data = typeof result === 'string' ? JSON.parse(result) : result;

                // Support grouped payloads or flat arrays; guard nulls
                if (Array.isArray(data) && data.length && Array.isArray(data[0].items)) {
                    const all = [];
                    data.forEach(g => {
                        const groupType = g.Type_de_Document__c || g['Type de Document'] || 'Général';
                        const items = Array.isArray(g.items) ? g.items : [];
                        items.forEach(it => {
                            all.push({
                                label: it.Label || it.MasterLabel || it.label || '',
                                masterLabel: it.MasterLabel || it.Label || it.label || '',
                                value: it.Id || it.id || it.value || it.MasterLabel || it.Label,
                                ...this.normalizeDocType(it.Type_de_Document__c || it['Type de Document'] || groupType || 'Dossier Administratif'),
                                checked: false,
                                custom: false
                            });
                        });
                    });
                    this.options = all;
                } else if (Array.isArray(data)) {
                    this.options = data.map(c => ({
                        label: c.MasterLabel || c.Label || c.label || '',
                        masterLabel: c.MasterLabel || c.Label || c.label || '',
                        value: c.QualifiedApiName || c.Id || c.value || c.MasterLabel || c.Label,
                        ...this.normalizeDocType(c.Type_de_Document__c || c['Type de Document'] || 'Dossier Administratif'),
                        checked: false,
                        custom: false
                    }));
                } else {
                    this.options = [];
                }

                this._processMetadata([...this.options, ...this.customEntries]);
                this.loading = false;
            })
            .catch(err => { 
                this.error = err; 
                this.loading = false; 
                console.error(err);
            });
    }

    _processMetadata(allAvailableItems) {
        const groupsMap = new Map();
        
        // Build groups directly from combined arrays
        allAvailableItems.forEach(it => {
            const groupName = it.docTypeLabel;
            if (!groupsMap.has(groupName)) {
                groupsMap.set(groupName, []);
            }
            groupsMap.get(groupName).push(it);
        });

        // 3. Convert Map to Array for Template, putting "Personnalisé" first if it exists
        const sortedKeys = Array.from(groupsMap.keys()).sort((a, b) => {
            if (a === 'Personnalisé') return -1;
            if (b === 'Personnalisé') return 1;
            return a.localeCompare(b);
        });

        this.groups = sortedKeys.map(key => ({
            docTypeLabel: key,
            items: groupsMap.get(key),
            open: true,
            openIcon: 'utility:chevrondown'
        }));

        this._updateSelectedJson();
    }

    handleRowClick(e) {
        const val = e.currentTarget.dataset.value;
        // Toggle checked status in both arrays
        this.options = this.options.map(o => o.value === val ? { ...o, checked: !o.checked } : o);
        this.customEntries = this.customEntries.map(o => o.value === val ? { ...o, checked: !o.checked } : o);
        
        // Rebuild groups to reflect updated checked states
        this._processMetadata([...this.options, ...this.customEntries]);
    }

    selectAllGroup(e) {
        e.stopPropagation();
        const docTypeLabel = e.currentTarget.dataset.doctype;
        const group = this.visibleGroups.find(g => g.docTypeLabel === docTypeLabel);
        const shouldSelect = !group.items.every(i => i.checked);
        const targetIds = group.items.map(i => i.value);

        this.options = this.options.map(o => targetIds.includes(o.value) ? { ...o, checked: shouldSelect } : o);
        this.customEntries = this.customEntries.map(o => targetIds.includes(o.value) ? { ...o, checked: shouldSelect } : o);
        
        // Rebuild groups to reflect updated checked states
        this._processMetadata([...this.options, ...this.customEntries]);
    }

    toggleGroup(e) {
        const docType = e.currentTarget.dataset.doctype;
        this.groups = this.groups.map(g => 
            g.docTypeLabel === docType ? { ...g, open: !g.open, openIcon: !g.open ? 'utility:chevrondown' : 'utility:chevronright' } : g
        );
    }

    setSearchTerm(e) {
        const raw = (e && e.target && e.target.value) || '';
        this.searchTerm = String(raw).toLowerCase();
    }

    handleFinalize() { this.dispatchEvent(new FlowNavigationNextEvent()); }

    _updateSelectedJson() {
        const selected = [...this.options, ...this.customEntries]
            .filter(o => o.checked)
            .map(o => ({
                name: o.label,
                docType: o.docTypeCode
            }));
            
        this.selectedJson = JSON.stringify(selected);
        this.dispatchEvent(new CustomEvent('selectionchange', { detail: { selectedJson: this.selectedJson } }));
    }

    // Dynamic UI transformations for pills and selection highlights
    get visibleGroups() {
        return this.groups.map(g => {
            const term = (this.searchTerm || '').toLowerCase();
            const filteredItems = g.items.filter(i => 
                ((i.label || '').toLowerCase().includes(term)) || 
                ((i.docTypeLabel || '').toLowerCase().includes(term))
            ).map(it => {
                return {
                    ...it,
                    cardClass: it.checked ? 'item-card is-selected' : 'item-card',
                    displayLabel: it.label || '',
                    displayDocType: it.docTypeLabel || ''
                };
            });

            const selectedCount = filteredItems.filter(i => i.checked).length;
            return {
                ...g,
                items: filteredItems,
                selectedCount,
                selectLabel: (filteredItems.length > 0 && filteredItems.every(i => i.checked)) ? 'Tout effacer' : 'Tout sélectionner',
                counterClass: `slds-badge slds-m-left_small counter-badge ${selectedCount > 0 ? 'counter-badge-active' : ''}`
            };
        }).filter(g => g.items.length > 0);
    }
}