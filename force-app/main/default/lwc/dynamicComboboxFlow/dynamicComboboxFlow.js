import { LightningElement, api, track } from 'lwc';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent, FlowNavigationBackEvent } from 'lightning/flowSupport';
import getRecords from '@salesforce/apex/DynamicComboboxController.getRecords';
import getBrandColor from '@salesforce/apex/OrgThemeController.getBrandColor';

export default class DynamicComboboxFlow extends LightningElement {
    @api title = 'Configuration analytique';
    @api subtitle = 'Veuillez sélectionner les segments pour cet import';
    @api comboboxConfig; // JSON string input
    @api selectedFieldApis; // NEW JSON array of selected field API names
    @api selectedValues; // JSON string output
    @api appIdentifier; // Application identifier for branding lookup

    // Color properties - can be set by parent app/Flow
    @api brandColor = 'var(--slds-g-color-brand-base, #0070D2)';
    @api errorColor = 'var(--slds-g-color-status-error, #EA001E)';
    @api backgroundColor = 'var(--slds-g-color-neutral-white, #ffffff)';
    @api textColor = 'var(--slds-g-color-neutral-text, #0f172a)';
    @api textSoftColor = 'var(--slds-g-color-neutral-text-weak, #64748b)';
    @api borderColor = 'var(--slds-g-color-border-base, #e2e8f0)';
    @api cardBorderColor = 'var(--slds-g-color-border-base, #e2e8f0)';
    @api tileBackgroundColor = 'var(--slds-g-color-neutral-white, #ffffff)';
    @api tileBorderColor = 'var(--slds-g-color-border-base, #e2e8f0)';
    @api tileBorderHoverColor = 'var(--slds-g-color-border-subtle, #cbd5e1)';
    @api badgeBackgroundColor = 'var(--slds-g-color-neutral-background-alt, #f8fafc)';
    @api footerBackgroundColor = 'var(--slds-g-color-neutral-white, #ffffff)';
    @api footerBorderColor = 'var(--slds-g-color-border-base, #e2e8f0)';
    @api successColor = 'var(--slds-g-color-status-success-base, #22c55e)';

    /**
     * preserveSelections: when true, the component will apply `defaultValue` from the config
     * when false (default) the comboboxes start empty on every load/refresh.
     */
    @api preserveSelections = false;

    @track comboData = [];
    @track isLoading = false;

    connectedCallback() {
        // Fetch org brand color if not explicitly provided
        this._loadOrgBrandColor();
        
        // Apply colors to host element
        this._applyColors();
        
        if (!this.comboboxConfig) return;

        try {
            this.isLoading = true;
            // Sanitize possible HTML-wrapped JSON (Flow Designer may wrap text in <p> or entities)
            const raw = this._stripHtml(this.comboboxConfig);
            const config = Array.isArray(raw) ? raw : JSON.parse(raw);
            
            // Prepare the placeholders to maintain ORDER while async requests run
            const preserve = !!this.preserveSelections;
            this.comboData = config.map((item, i) => ({
                key: item.key,
                label: item.label,
                displayIndex: i + 1,
                options: [],
                // only apply defaultValue when preserveSelections is true
                value: preserve ? (item.defaultValue || null) : null
            }));

            // If we are not preserving selections, clear any previous outputs so the flow does not
            // reuse old values between refreshes
            if (!preserve) {
                this.selectedValues = JSON.stringify({});
                this.selectedFieldApis = JSON.stringify([]);
                this.dispatchEvent(new FlowAttributeChangeEvent('selectedValues', this.selectedValues));
                this.dispatchEvent(new FlowAttributeChangeEvent('selectedFieldApis', this.selectedFieldApis));
            }

            // Launch all data resolution tasks simultaneously. If config provides inline options, use them;
            // otherwise call Apex to fetch records when sObject is present.
            const promises = config.map(item => {
                if (item.options && Array.isArray(item.options)) {
                    // already formatted as options
                    this.comboData = this.comboData.map(c => c.key === item.key ? { ...c, options: item.options } : c);
                    return Promise.resolve();
                }

                if (item.sObject) {
                    // Trim incoming config values to avoid accidental spaces
                    const so = (item.sObject || '').trim();
                    const lf = (item.labelField || '').trim();
                    return getRecords({
                        sObjectName: so,
                        labelField: lf,
                        whereClause: item.where,
                        distinct: !!item.distinct
                    }).then(data => {
                        // Deduplicate returned options by value (some controllers may accidentally return duplicates)
                        const uniq = this._uniqueOptions(data);
                        this.comboData = this.comboData.map(c => c.key === item.key ? { ...c, options: uniq } : c);
                    }).catch(err => {
                        // keep options empty on error
                        console.error('getRecords error for', item.sObject, err);
                    });
                }

                // No sObject and no inline options — leave options empty
                return Promise.resolve();
            });

            Promise.all(promises).finally(() => {
                this.isLoading = false;
                this.updateSelectedValues();
            });

        } catch (e) {
            console.error('Erreur de parsing config JSON:', e);
            this.isLoading = false;
        }
    }

    _applyColors() {
        this.template.host.style.setProperty('--b-blue', this.brandColor);
        this.template.host.style.setProperty('--b-red', this.errorColor);
        this.template.host.style.setProperty('--surface', this.backgroundColor);
        this.template.host.style.setProperty('--text-heavy', this.textColor);
        this.template.host.style.setProperty('--text-soft', this.textSoftColor);
        this.template.host.style.setProperty('--border', this.borderColor);
        this.template.host.style.setProperty('--card-border', this.cardBorderColor);
        this.template.host.style.setProperty('--tile-background', this.tileBackgroundColor);
        this.template.host.style.setProperty('--tile-border', this.tileBorderColor);
        this.template.host.style.setProperty('--tile-border-hover', this.tileBorderHoverColor);
        this.template.host.style.setProperty('--badge-background', this.badgeBackgroundColor);
        this.template.host.style.setProperty('--footer-background', this.footerBackgroundColor);
        this.template.host.style.setProperty('--footer-border', this.footerBorderColor);
        this.template.host.style.setProperty('--success-color', this.successColor);
    }

    _loadOrgBrandColor() {
        // Only fetch org brand color if not explicitly provided
        if (this.brandColor && this.brandColor !== 'var(--slds-g-color-brand-base, #0070D2)') {
            return; // Parent provided a custom brand color
        }

        getBrandColor({ appIdentifier: this.appIdentifier })
            .then(color => {
                if (color && color !== '#0070D2') {
                    this.brandColor = color;
                    this._applyColors();
                }
            })
            .catch(error => {
                console.warn('Could not fetch app branding color:', error);
            });
    }

    constructor() {
        super();
        // inject global style once to constrain SLDS combobox dropdown height and make it scrollable
        if (typeof document !== 'undefined' && !document.getElementById('dynamic-combobox-global-styles')) {
            const style = document.createElement('style');
            style.id = 'dynamic-combobox-global-styles';
            style.innerText = `
/* Constrain SLDS combobox dropdowns to ~5 items and make them scrollable */
.slds-listbox.slds-listbox_vertical,
.slds-dropdown .slds-listbox.slds-listbox_vertical,
.slds-dropdown__list,
.slds-dropdown__content {
    max-height: 220px !important;
    overflow-y: auto !important;
    position: absolute !important;
    z-index: 2147483647;
}
            `.trim();
            document.head.appendChild(style);
        }
    }

    handleChange(event) {
        const key = event.target.dataset.key;
        const value = event.detail.value;

        this.comboData = this.comboData.map(c =>
            c.key === key ? { ...c, value } : c
        );

        this.updateSelectedValues();
    }

    handleClear(event) {
        const key = event.currentTarget.dataset.key;
        if (!key) return;

        this.comboData = this.comboData.map(c =>
            c.key === key ? { ...c, value: null } : c
        );

        this.updateSelectedValues();
    }

updateSelectedValues() {
    const values = {};
    const fields = [];

    this.comboData.forEach(c => {
        if (c.value) {
            values[c.key] = c.value;
            fields.push(c.key);
        }
    });

    // Existing output (JSON object)
    this.selectedValues = JSON.stringify(values);
    this.dispatchEvent(
        new FlowAttributeChangeEvent('selectedValues', this.selectedValues)
    );

    // NEW reusable output (JSON array of fields)
    this.selectedFieldApis = JSON.stringify(fields);
    this.dispatchEvent(
        new FlowAttributeChangeEvent('selectedFieldApis', this.selectedFieldApis)
    );
}


    get hasData() {
        return this.comboData.length > 0;
    }

    // Remove HTML tags and decode common HTML entities that Flow may inject
    _stripHtml(raw) {
        if (!raw || typeof raw !== 'string') return raw;
        // Remove HTML tags
        let s = raw.replace(/<[^>]*>/g, '');
        // Decode common entities
        s = s.replace(/&nbsp;/g, ' ');
        s = s.replace(/&quot;/g, '"');
        s = s.replace(/&amp;/g, '&');
        s = s.replace(/&lt;/g, '<');
        s = s.replace(/&gt;/g, '>');
        // Trim and return
        return s.trim();
    }

    // Keep first option per unique value
    _uniqueOptions(options) {
        if (!Array.isArray(options)) return options || [];
        const seen = new Set();
        const out = [];
        for (const o of options) {
            const v = (o && o.value !== undefined) ? String(o.value) : null;
            if (v === null) continue;
            if (!seen.has(v)) {
                seen.add(v);
                out.push(o);
            }
        }
        return out;
    }
    handleNext() { this.dispatchEvent(new FlowNavigationNextEvent()); }
}