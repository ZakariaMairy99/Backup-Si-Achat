import { LightningElement, api, track } from 'lwc';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent, FlowNavigationBackEvent } from 'lightning/flowSupport';

export default class flexibleComboBoxScreen extends LightningElement {
    // UI Config
    @api title = 'Configuration';
    @api subtitle = 'Veuillez remplir les informations ci-dessous';
    @api stepLabel = 'Étape 1 sur 3';
    @api nextButtonLabel = 'Suivant';

    // ABSTRACT DATA MODEL
    // This expects a JSON string: [{"key":"dept", "label":"Département", "options": [...], "required": true}]
    @api configJson; 
    // Alternative Flow binding: headers (JSON string) — kept for Flow property name compatibility
    _headersJson = '';
    @api
    get headers() {
        return this._headersJson;
    }
    set headers(val) {
        this._headersJson = val;
        // mirror into configJson so parsing logic is unified
        this.configJson = val;
        this._parseConfig();
    }
    
    // OUTPUT
    // Returns a JSON string: {"dept": "selected_value", "entity": "selected_value"}
    @api resultJson;

    @track fields = [];
    @track responses = {};

    connectedCallback() {
        this._parseConfig();
    }

    _parseConfig() {
        if (!this.configJson) return;
        try {
            const parsed = JSON.parse(this.configJson);
            if (!Array.isArray(parsed)) return;
            this.fields = parsed.map(f => ({
                ...f,
                value: f.value || '',
                placeholder: f.placeholder || 'Sélectionner...'
            }));

            // Initialize responses
            this.responses = {};
            this.fields.forEach(f => {
                this.responses[f.key] = f.value || '';
            });
            this.sync();
        } catch (e) {
            console.error('Erreur de parsing configJson', e);
        }
    }

    handleFieldChange(event) {
        const key = event.target.name;
        const val = event.detail.value;
        
        this.responses[key] = val;
        this.sync();
    }

    sync() {
        this.resultJson = JSON.stringify(this.responses);
        this.dispatchEvent(new FlowAttributeChangeEvent('resultJson', this.resultJson));
    }

    handleNext() { this.dispatchEvent(new FlowNavigationNextEvent()); }
    handleBack() { this.dispatchEvent(new FlowNavigationBackEvent()); }
}