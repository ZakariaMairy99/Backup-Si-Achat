import { LightningElement, api, track } from 'lwc';
import { FlowNavigationNextEvent, FlowNavigationBackEvent } from 'lightning/flowSupport';
export default class CsvFieldMapper extends LightningElement {
    @api csvHeadersJson = '';
    @api title = 'Mapper les colonnes CSV';
    @api subtitle = 'Associez chaque colonne CSV au champ Salesforce correspondant';
    @api targetFieldsJson = '';
    
    // Color properties - can be set by parent app
    @api brandColor = 'var(--slds-g-color-brand-base, #0070D2)';
    @api errorColor = 'var(--slds-g-color-status-error, #EA001E)';
    @api backgroundColor = 'var(--slds-g-color-neutral-white, #ffffff)';
    @api pageBackgroundColor = 'var(--slds-g-color-neutral-background, #f3f3f3)';
    @api textColor = 'var(--slds-g-color-neutral-text, #0f172a)';
    @api textSoftColor = 'var(--slds-g-color-neutral-text-weak, #64748b)';
    @api borderColor = 'var(--slds-g-color-border-base, #e2e8f0)';
    
    // Optional: JSON array of target field API names to exclude from mapping options
    // Example: ["Entity__c","Cost_Center__c","Purchase_Family_Code__c","Department__c"]
    _excludeTargetApisJson = '';
    @api
    get excludeTargetApisJson() {
        return this._excludeTargetApisJson;
    }
    set excludeTargetApisJson(value) {
        this._excludeTargetApisJson = value;
        if (this.initialised) {
            this._parseExcludedApis();
            this.computeOptionsForAll();
            this.pushOutput();
        }
    }

    connectedCallback() {
        // Apply colors to host element
        this._applyColors();
    }

    _applyColors() {
        this.template.host.style.setProperty('--b-blue', this.brandColor);
        this.template.host.style.setProperty('--b-red', this.errorColor);
        this.template.host.style.setProperty('--surface', this.backgroundColor);
        this.template.host.style.setProperty('--bg-page', this.pageBackgroundColor);
        this.template.host.style.setProperty('--text-heavy', this.textColor);
        this.template.host.style.setProperty('--text-soft', this.textSoftColor);
        this.template.host.style.setProperty('--border', this.borderColor);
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

    // Optional: JSON array of CSV header names to hide entire rows from mapping UI
    // Example: ["Entité","Centre de coût","Code Famille Achat","Département"]
    _excludeCsvHeadersJson = '';
    @api
    get excludeCsvHeadersJson() {
        return this._excludeCsvHeadersJson;
    }
    set excludeCsvHeadersJson(value) {
        this._excludeCsvHeadersJson = value;
        if (this.initialised) {
            this._parseExcludedHeaders();
            // rebuild headers and options
            this.computeOptionsForAll();
            this.pushOutput();
        }
    }

    // Internal backing field for mappingJson with explicit getter/setter so Flow reliably reads it
    @track _mappingJson = '[]';
    @api
    get mappingJson() {
        return this._mappingJson;
    }
    set mappingJson(value) {
        // always normalize to a string
        try {
            this._mappingJson = (value === undefined || value === null) ? '[]' : String(value);
        } catch (e) {
            this._mappingJson = '[]';
        }
    }

    @track headers = [];
    @track targetFields = [];
    @track utf8Accepted = true;
    @track initialised = false;
    @track errorMessage = '';
    @track excludedApiSet = new Set();
    @track excludedHeaderSet = new Set();

    connectedCallback() {
        this.initialised = false;
        this.errorMessage = '';
        this.initIfReady();
    }

    renderedCallback() {
        this.initIfReady();
    }

    initIfReady() {
        if (this.initialised) return;

        const hasHeaders = typeof this.csvHeadersJson === 'string' && this.csvHeadersJson.trim() !== '';
        const hasFields  = typeof this.targetFieldsJson === 'string' && this.targetFieldsJson.trim() !== '';

        if (!hasHeaders && !hasFields) return;

        this.errorMessage = '';

        /* -------------------------
           PARSE HEADERS
        -------------------------- */
        try {
            let parsed = hasHeaders ? JSON.parse(this.csvHeadersJson) : [];
            if (!Array.isArray(parsed)) throw new Error('headers not array');

            // Remove BOM on first element and trim tokens
            parsed = parsed.map((v, idx) => {
                let t = typeof v === 'string' ? v : String(v);
                if (idx === 0) t = t.replace(/^\uFEFF/, '');
                return t.trim();
            });

            // Drop obvious non-header tokens (data rows that leaked into header array)
            parsed = parsed.filter((v, idx) => {
                if (idx === 0) return true;
                if (!v || v.length === 0) return false;
                if (/^\d+(\.\d+)?$/.test(v)) return false;
                if (/[\d]{1,2}[\/\-][\d]{1,2}[\/\-][\d]{2,4}/.test(v)) return false;
                if (v.includes(',')) return false;
                if (v.length > 80) return false;
                return true;
            });

            // Build header models, applying header exclusions if provided
            this._parseExcludedHeaders();

            this.headers = parsed
                .filter(h => !this.excludedHeaderSet.has(h))
                .map(h => ({ name: h, selectedApi: '' }));
        } catch (err) {
            this.headers = [];
            this.errorMessage = 'Échec de l\'analyse des en-têtes CSV.';
            // eslint-disable-next-line no-console
            console.error('parse headers error', err);
        }
        /* -------------------------
           PARSE TARGET FIELDS
        -------------------------- */
        try {
            const parsedFields = hasFields ? JSON.parse(this.targetFieldsJson) : [];
            if (!Array.isArray(parsedFields)) throw new Error('fields not array');
            this.targetFields = parsedFields;
        } catch (err) {
            this.targetFields = [];
            this.errorMessage += ' Échec de l\'analyse des champs cibles (JSON).';
            // eslint-disable-next-line no-console
            console.error('parse target fields error', err);
        }

        // parse excluded headers and api names using helper functions
        this._parseExcludedApis();
        this._parseExcludedHeaders();

        /* -------------------------
           PARSE EXCLUDED API NAMES (optional)
        -------------------------- */
        this._parseExcludedApis();

        // push initial mapping (empty selections) so Flow has a starting value
        // compute per-row options and utf8 state
        this.computeOptionsForAll();
        this.checkUtf8();
        this.pushOutput();
        this.initialised = true;
    }

    // Build options for a given targetFields list
    buildOptions(fields) {
        return fields.map(f => ({ label: f.label, value: f.apiName }));
    }

    // Compute options for all header rows taking into account selections, exclusions and special rules
    computeOptionsForAll() {
        if (!Array.isArray(this.headers)) return;
        // Collect selected values except for blanks
        const selected = this.headers.map(h => h.selectedApi).filter(v => v);

        this.headers = this.headers.map((h, idx) => {
            // start with full set
            let pool = Array.isArray(this.targetFields) ? this.targetFields.slice() : [];

            // If header contains 'Date Year' (case-insensitive), filter pool to only matching labels
            const isDateYearHeader = /date\s*year/i.test(h.name || '');
            if (isDateYearHeader) {
                pool = pool.filter(f => /date\s*year/i.test(f.label || ''));
            }

            // Exclude already selected values from other rows
            pool = pool.filter(f => {
                // allow current selection to remain available for this row
                if (h.selectedApi && f.apiName === h.selectedApi) return true;
                return !selected.includes(f.apiName);
            });

            // Exclude fields explicitly provided via screen (excludeTargetApisJson)
            if (this.excludedApiSet && this.excludedApiSet.size > 0) {
                pool = pool.filter(f => !this.excludedApiSet.has(f.apiName));
            }

            return Object.assign({}, h, { options: this.buildOptions(pool) });
        });
    }

    // Check headers for obvious UTF-8 problems and set utf8Accepted flag
    checkUtf8() {
        // If any header contains replacement char or "Ã" sequences commonly produced by wrong-encoding, mark as not accepted
        const badPattern = /\uFFFD|�|Ã[A-Za-zÀ-ÿ]?/;
        this.utf8Accepted = true;
        for (const h of this.headers) {
            if (!h || !h.name) continue;
            if (badPattern.test(h.name)) {
                this.utf8Accepted = false;
                break;
            }
        }
    }

    handleChange(event) {
        const idx = event.target.dataset.idx;
        if (idx === undefined || !this.headers[idx]) return;
        this.headers[idx].selectedApi = event.detail.value;
        // recompute available options for other rows to remove this selection
        this.computeOptionsForAll();
        this.pushOutput();
    }

    handleClearMapping(event) {
        const idx = event.currentTarget.dataset.idx;
        if (idx === undefined || !this.headers[idx]) return;
        // clear selection for this header
        this.headers[idx].selectedApi = '';
        // recompute options and push update to Flow
        this.computeOptionsForAll();
        this.pushOutput();
    }

    handleAutoMap() {
        this.autoMapByName();
    }

    handleClearAll() {
        if (!Array.isArray(this.headers)) return;
        this.headers = this.headers.map(h => ({ ...h, selectedApi: '' }));
        this.computeOptionsForAll();
        this.pushOutput();
    }

    // Normalize string for comparison: remove diacritics, lowercase, remove non-alphanumerics
    _normalize(str) {
        if (str === undefined || str === null) return '';
        try {
              let s = String(str).toLowerCase().trim();
              // NFD normalize and strip diacritics (e.g., é -> e)
              if (s.normalize) {
                 s = s.normalize('NFD').replace(/[ --]/g, '');
                 s = s.replace(/[ -]/g, function(c) { return c; });
                 s = s.normalize('NFD').replace(/[ - ]/g, '');
              }
              // remove diacritic marks produced by NFD
              s = s.replace(/[ - ]/g, '');
              // proper diacritic strip: remove combining marks U+0300 - U+036F
              s = s.replace(/[ - ]/g, '');
              s = s.normalize ? s.normalize('NFD').replace(/[ - ]/g, '') : s;
              // The above replacement lines are intentionally conservative for older runtimes;
              // Use a focused diacritic-remove for common combining marks
              s = s.replace(/[ - ]/g, '');
              // Remove combining diacritics (correct regex)
              s = s.replace(/[\u0300-\u036f]/g, '');
              // Replace non-alphanumeric characters with space to preserve token boundaries
              s = s.replace(/[^a-z0-9\s]/g, ' ');
              // Collapse whitespace
              s = s.replace(/\s+/g, ' ').trim();
              // For matching key, remove spaces so "Code Famille Achat" -> "codefamilleachat"
              return s.replace(/\s+/g, '');
        } catch (e) {
              return String(str).toLowerCase().replace(/[^a-z0-9]/g, '');
        }
    }

    autoMapByName() {
        if (!Array.isArray(this.headers) || !Array.isArray(this.targetFields)) return;

            // build lookup from normalized label and apiName to apiName and token sets for fuzzy matching
            // Exclude fields that are in the excluded list from auto-mapping
            const lookup = new Map();
            const tokenMap = new Map(); // apiName -> Set(tokens)
            for (const f of this.targetFields) {
                // Skip excluded fields
                if (this.excludedApiSet && this.excludedApiSet.has(f.apiName)) continue;

                const labelKey = this._normalize(f.label || '');
                const apiKey = this._normalize(f.apiName || '');
                if (labelKey) lookup.set(labelKey, f.apiName);
                if (apiKey) lookup.set(apiKey, f.apiName);

                // build token set from label (split on spaces before we removed them)
                const rawLabel = (f.label || '').toLowerCase();
                const normLabel = rawLabel.normalize ? rawLabel.normalize('NFD').replace(/[\u0300-\u036f]/g, '') : rawLabel;
                const tokens = normLabel.split(/[^a-z0-9]+/).filter(t => t && t.length > 0);
                tokenMap.set(f.apiName, new Set(tokens));
            }

            // apply mapping where header normalizes to a known field, else try fuzzy token overlap
            // Only auto-map headers that are currently empty to preserve existing mappings
            this.headers = this.headers.map(h => {
                // Skip headers that already have a mapping
                if (h.selectedApi && String(h.selectedApi).trim() !== '') {
                    return { ...h };
                }

                const headerRaw = (h.name || '').toLowerCase();
                const headerKey = this._normalize(h.name || '');
                // exact normalized match
                if (headerKey && lookup.has(headerKey)) {
                    return { ...h, selectedApi: lookup.get(headerKey) };
                }

                // fuzzy token matching
                const normHeader = headerRaw.normalize ? headerRaw.normalize('NFD').replace(/[\u0300-\u036f]/g, '') : headerRaw;
                const headerTokens = normHeader.split(/[^a-z0-9]+/).filter(t => t && t.length > 0);
                if (headerTokens.length === 0) return { ...h };

                let bestMatch = null;
                let bestScore = 0;
                for (const [apiName, tokensSet] of tokenMap.entries()) {
                    let matches = 0;
                    for (const t of headerTokens) if (tokensSet.has(t)) matches++;
                    // require at least 50% of header tokens to match (and at least 1)
                    const score = matches / headerTokens.length;
                    if (matches > 0 && score > bestScore) {
                        bestScore = score;
                        bestMatch = apiName;
                    }
                }

                if (bestMatch && bestScore >= 0.5) {
                    return { ...h, selectedApi: bestMatch };
                }
                return { ...h };
            });

        this.computeOptionsForAll();
        this.pushOutput();
    }

    pushOutput() {
        const mapping = this.headers.map(h => ({ csvHeader: h.name, targetApi: h.selectedApi || '' }));
        try {
            const s = JSON.stringify(mapping);
            // set via setter so _mappingJson is updated
            this.mappingJson = s;
        } catch (e) {
            this.mappingJson = '[]';
        }

        // Dispatch a compatibility event so screen frameworks (older runtimes) see the change
        this.dispatchEvent(new CustomEvent('mappingchange', { detail: { mapping: this.mappingJson } }));
        // Also dispatch standard event name sometimes used by flows
        this.dispatchEvent(new CustomEvent('valuechange', { detail: { mapping: this.mappingJson } }));
    }

    get hasData() {
        return this.headers && this.headers.length > 0 && this.targetFields && this.targetFields.length > 0;
    }

    get isUtf8Invalid() {
        return this.utf8Accepted === false;
    }

    // Preview rows - empty for now, can be populated if CSV preview data is passed
    @track previewRows = [];

    get mappingComplete() {
        if (!Array.isArray(this.headers) || this.headers.length === 0) return false;
        return this.headers.every(h => h && h.selectedApi && String(h.selectedApi).trim() !== '');
    }

    // Helper to parse excludeTargetApisJson into set
    _parseExcludedApis() {
        this.excludedApiSet = new Set();
        try {
            const ex = this.excludeTargetApisJson && String(this.excludeTargetApisJson).trim() !== ''
                ? JSON.parse(this.excludeTargetApisJson)
                : [];
            if (Array.isArray(ex)) {
                ex.forEach(v => {
                    if (typeof v === 'string' && v.trim() !== '') this.excludedApiSet.add(v.trim());
                });
            }
        } catch (err) {
            // eslint-disable-next-line no-console
            console.warn('excludeTargetApisJson parse error', err);
        }
    }

    // Helper to parse excludeCsvHeadersJson into set
    _parseExcludedHeaders() {
        this.excludedHeaderSet = new Set();
        try {
            const exHeaders = this.excludeCsvHeadersJson && String(this.excludeCsvHeadersJson).trim() !== ''
                ? JSON.parse(this.excludeCsvHeadersJson)
                : [];
            if (Array.isArray(exHeaders)) {
                exHeaders.forEach(v => {
                    if (typeof v === 'string' && v.trim() !== '') this.excludedHeaderSet.add(v.trim());
                });
            }
        } catch (e) {
            // eslint-disable-next-line no-console
            console.warn('excludeCsvHeadersJson parse error', e);
        }
    }

    get nextDisabled() {
        // Keep Suivant disabled on the mapping screen per UX requirement
        return true;
    }

    handleNextClick() {
        this.dispatchEvent(new FlowNavigationNextEvent());
    }

    handlePrevClick() {
        this.dispatchEvent(new FlowNavigationBackEvent());
    }
}