import { LightningElement, api, track } from 'lwc';
import { FlowNavigationNextEvent, FlowNavigationBackEvent, FlowAttributeChangeEvent } from 'lightning/flowSupport';

export default class DynamicPicklists extends LightningElement {
    // PARAMETERS FROM FLOW
    @api configJson; // This is the string containing all picklists + options
    // Alternative configuration: a mapping of criterion ids to config objects
    @api configItemsJson;
    // Number of criteria to render when no config supplied
    @api criteriaCount;

    // Flow-bound Record/Picklist Choice Set bindings (optional)
    @api entityRecordChoice;
    @api entityPicklistChoice;
    @api departmentRecordChoice;
    @api departmentPicklistChoice;
    @api costCenterRecordChoice;
    @api costCenterPicklistChoice;
    @api familyCodeRecordChoice;
    @api familyCodePicklistChoice;

    // OUTPUT TO FLOW
    // Backwards-compatible output name
    @api outputValuesJson; // legacy name
    // Meta-exposed output names
    @api selectedValuesJson;
    @api excludedApiNamesJson;
    @api selectedFields;

    @track picklistData = [];

    connectedCallback() {
        // Prefer an explicit configJson (array form)
        if (this.configJson) {
            try {
                const parsed = JSON.parse(this.configJson);
                if (Array.isArray(parsed)) {
                    this.picklistData = parsed.map(item => ({
                        ...item,
                        selectedValue: item.defaultValue || '',
                        placeholder: item.placeholder || 'Sélectionner une option...'
                    }));
                } else if (parsed && typeof parsed === 'object') {
                    // If an object mapping provided, convert to array preserving keys
                    this.picklistData = Object.keys(parsed).map(key => ({
                        id: key,
                        apiName: parsed[key].apiName || `Criteria_${key}`,
                        label: parsed[key].label || `Critère ${key}`,
                        options: parsed[key].options || [],
                        selectedValue: parsed[key].defaultValue || '',
                        placeholder: parsed[key].placeholder || 'Sélectionner une option...'
                    }));
                }
                this.updateOutputJson();
                return;
            } catch (error) {
                console.error('Invalid Configuration JSON provided to DynamicPicklists component', error);
            }
        }

        // Next, accept a mapping-style config in `configItemsJson`
        if (this.configItemsJson) {
            try {
                const parsed = JSON.parse(this.configItemsJson);
                if (parsed && typeof parsed === 'object') {
                    this.picklistData = Object.keys(parsed).map((key, index) => ({
                        id: key,
                        apiName: parsed[key].apiName || `Criteria_${index+1}`,
                        label: parsed[key].label || `Critère ${index+1}`,
                        options: parsed[key].options || [],
                        selectedValue: parsed[key].defaultValue || '',
                        placeholder: parsed[key].placeholder || 'Sélectionner une option...'
                    }));
                }
                this.updateOutputJson();
                return;
            } catch (error) {
                console.error('Invalid configItemsJson provided', error);
            }
        }

        // Next, accept Flow RecordChoiceSet or PicklistChoiceSet bindings for common fields
        const choiceSets = [
            { prop: this.entityRecordChoice, picklistName: 'Entity__c', label: 'Entity' },
            { prop: this.entityPicklistChoice, picklistName: 'Entity__c', label: 'Entity' },
            { prop: this.departmentRecordChoice, picklistName: 'Department__c', label: 'Department' },
            { prop: this.departmentPicklistChoice, picklistName: 'Department__c', label: 'Department' },
            { prop: this.costCenterRecordChoice, picklistName: 'CostCenter__c', label: 'Cost Center' },
            { prop: this.costCenterPicklistChoice, picklistName: 'CostCenter__c', label: 'Cost Center' },
            { prop: this.familyCodeRecordChoice, picklistName: 'FamilyCode__c', label: 'Family Code' },
            { prop: this.familyCodePicklistChoice, picklistName: 'FamilyCode__c', label: 'Family Code' }
        ];

        const built = [];
        choiceSets.forEach(cs => {
            const options = this._choicesFromResource(cs.prop);
            if (options && options.length) {
                built.push({
                    id: cs.picklistName,
                    apiName: cs.picklistName,
                    label: cs.label,
                    options,
                    selectedValue: '',
                    placeholder: `Sélectionner ${cs.label}...`
                });
            }
        });

        if (built.length) {
            this.picklistData = built;
            this.updateOutputJson();
            return;
        }

        // Finally, if a numeric criteriaCount is provided, create empty placeholders
        const count = parseInt(this.criteriaCount, 10);
        if (!isNaN(count) && count > 0) {
            this.picklistData = Array.from({ length: count }).map((_, i) => ({
                id: `crit_${i+1}`,
                apiName: `Criteria_${i+1}`,
                label: `Critère ${i+1}`,
                options: [],
                selectedValue: '',
                placeholder: 'Sélectionner une option...'
            }));
            this.updateOutputJson();
        }
    }

    handleValueChange(event) {
        const apiName = event.target.name;
        const value = event.detail.value;

        // Update internal track array
        this.picklistData = this.picklistData.map(item => {
            if (item.apiName === apiName) {
                return { ...item, selectedValue: value };
            }
            return item;
        });

        this.updateOutputJson();
    }

    /**
     * Convert a Flow resource (record choice set or picklist choice set) into
     * an array of options { label, value }.
     * Accepts either an array, an object with `.choices`, or a JSON string.
     */
    _choicesFromResource(resource) {
        if (!resource) return null;
        try {
            // If Flow passes JS objects, use them directly
            if (Array.isArray(resource)) return resource.map(r => ({ label: r.label || r.name || r.Name || r.value, value: r.value || r.id || r.Id || r.value }));
            if (resource && resource.choices && Array.isArray(resource.choices)) return resource.choices.map(r => ({ label: r.label, value: r.value }));

            // Try parse JSON string
            if (typeof resource === 'string') {
                const parsed = JSON.parse(resource);
                if (Array.isArray(parsed)) return parsed.map(r => ({ label: r.label || r.name || r.Name || r.value, value: r.value || r.id || r.Id || r.value }));
                if (parsed && parsed.choices && Array.isArray(parsed.choices)) return parsed.choices.map(r => ({ label: r.label, value: r.value }));
            }
        } catch (e) {
            // ignore parsing errors
            console.warn('Unable to parse choice set resource', resource, e);
        }
        return null;
    }

    updateOutputJson() {
        // Convert the current state into a simple JSON map for the Flow
        const result = {};
        this.picklistData.forEach(item => {
            result[item.apiName] = item.selectedValue;
        });
        
        const jsonResult = JSON.stringify(result);

        // Set both legacy and meta-exposed outputs
        this.outputValuesJson = jsonResult;
        this.selectedValuesJson = jsonResult;
        this.selectedFields = jsonResult;
        // By default, no excluded API names
        this.excludedApiNamesJson = JSON.stringify([]);

        // Notify Flow of change (notify meta-exposed name first)
        this.dispatchEvent(new FlowAttributeChangeEvent('selectedValuesJson', this.selectedValuesJson));
        this.dispatchEvent(new FlowAttributeChangeEvent('outputValuesJson', this.outputValuesJson));
        this.dispatchEvent(new FlowAttributeChangeEvent('excludedApiNamesJson', this.excludedApiNamesJson));
        this.dispatchEvent(new FlowAttributeChangeEvent('selectedFields', this.selectedFields));
    }

    get picklistCount() {
        return this.picklistData.length;
    }

    handleNext() { this.dispatchEvent(new FlowNavigationNextEvent()); }
    handleBack() { this.dispatchEvent(new FlowNavigationBackEvent()); }
}