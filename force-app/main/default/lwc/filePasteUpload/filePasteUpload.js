import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent, FlowNavigationBackEvent } from 'lightning/flowSupport';
import createContentVersion from '@salesforce/apex/UploadController.createContentVersion';

export default class FilePasteUpload extends LightningElement {
    
    @api recordId; 
    // Allows Flow to pass an uploaded ContentVersion Id for the template
    @api templateContentVersionId;
    @api Content_Versions_Id;
    @api Content_Versions_Id_Collection = [];
    @api Content_Document_Ids = [];
    
    @api fileName = '';
    @api Soject; // Flow can pass the project/Soject name to build filename
    
    // Color properties - can be set by parent app
    @api brandColor = 'var(--slds-g-color-brand-base, #0070D2)';
    @api errorColor = 'var(--slds-g-color-status-error, #EA001E)';
    @api backgroundColor = 'var(--slds-g-color-neutral-white, #ffffff)';
    @api pageBackgroundColor = 'var(--slds-g-color-neutral-background, #f3f3f3)';
    @api textColor = 'var(--slds-g-color-neutral-text, #0f172a)';
    @api textSoftColor = 'var(--slds-g-color-neutral-text-weak, #64748b)';
    @api borderColor = 'var(--slds-g-color-border-base, #e2e8f0)';
    
    @track isUploading = false;
    @track uploadedFileSelected = false;
    @track isLocked = false; // Lock component after successful upload
    @track pasteText = '';
    @track headerFields = [];
    @api Csv_Header_Json;
    @track previewRows = [];
    @track previewLimit = 50;
    @track pasteMode = false; // when true, file upload disabled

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

    handleUploadFinished(event) {
        // Récupère les fichiers uploadés
        const uploadedFiles = event.detail.files;
        
        
        if (uploadedFiles && uploadedFiles.length > 0) {
            // Récupère le ContentVersionId et ContentDocumentId du premier fichier
            const contentVersionId = uploadedFiles[0].contentVersionId;
            const contentDocumentId = uploadedFiles[0].documentId;
            this.fileName = uploadedFiles[0].name;
            this.uploadedFileSelected = true;
            
            
            // Met à jour les variables pour le Flow
            this.Content_Versions_Id = contentVersionId; // String pour compatibilité
            this.Content_Versions_Id_Collection = [contentVersionId]; // Array pour le Loop
            this.Content_Document_Ids = [contentDocumentId];
            // disable paste area when file uploaded
            this.pasteText = '';
            this.headerFields = [];
            this.previewRows = [];
            this.pasteMode = false;
            
            // variables updated for Flow
            
            // Dispatch les événements pour le Flow
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id', contentVersionId));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id_Collection', [contentVersionId]));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Document_Ids', [contentDocumentId]));
            this.isLocked = true; // Lock after successful upload

            this.dispatchEvent(new ShowToastEvent({
                title: 'Succès',
                message: 'Fichier chargé avec succès : ' + uploadedFiles[0].name,
                variant: 'success'
            }));
            
        } else {
            // no files uploaded
        }
    }

    handleDownloadTemplate() {
        // kept for backward compatibility; open the resolved template URL
        try {
            window.open(this.templateUrl, '_blank');
            this.dispatchEvent(new ShowToastEvent({
                title: 'Téléchargement',
                message: 'Le modèle CSV s\'ouvre dans un nouvel onglet.',
                variant: 'info'
            }));
        } catch (e) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur',
                message: 'Impossible d\'ouvrir le modèle. Essayez en dehors du concepteur de Flow.',
                variant: 'error'
            }));
        }
    }

    get nextDisabled() {
        // enable next when a file was uploaded or when preview rows exist from pasted CSV
        return !(this.uploadedFileSelected || this.hasPreview);
    }

    handleNextClick() {
        // navigate to next screen in the Flow
        this.dispatchEvent(new FlowNavigationNextEvent());
    }

    handlePrevClick() {
        // navigate to previous screen in the Flow
        this.dispatchEvent(new FlowNavigationBackEvent());
    }

    get pasteUploadDisabled() {
        return this.isUploading || !(this.pasteText && this.pasteText.trim().length > 0);
    }

    get validateDisabled() {
        // Disable 'Valider & Charger' when uploading, when there's no paste text, or when a file is already selected/locked
        return this.pasteUploadDisabled || this.uploadedFileSelected || this.isLocked;
    }

    get clearDisabledComputed() {
        // Disable 'Effacer' when locked or when there's no paste text or when a file is selected
        return this.isLocked || !(this.pasteText && this.pasteText.trim().length > 0) || this.uploadedFileSelected;
    }

    generateFileName() {
        const now = new Date();
        const pad = (n) => (n < 10 ? '0' + n : n);
        const dd = pad(now.getDate());
        const mm = pad(now.getMonth() + 1);
        const yyyy = now.getFullYear();
        const hh = pad(now.getHours());
        const min = pad(now.getMinutes());
        const datePart = `${dd}-${mm}-${yyyy}_${hh}-${min}`;
        const prefix = (this.Soject || this.soject || 'Imported').replace(/[^a-zA-Z0-9-_]/g, '_');
        return `${prefix}_ImportedData_${datePart}.csv`;
    }

    handleFileNameChange(event) {
        this.fileName = event.target.value || this.fileName;
    }

    handlePasteChange(event) {
        this.pasteText = event.target.value;
        // when user types/pastes, disable file upload
        this.pasteMode = this.pasteText && this.pasteText.trim().length > 0;
        // generate filename when user pastes if none set yet
        if (this.pasteMode && (!this.fileName || this.fileName.trim().length === 0)) {
            this.fileName = this.generateFileName();
        }
        this.parsePreviewFromText();
    }

    handleClearPaste() {
        if (this.isLocked) return;
        this.pasteText = '';
        this.headerFields = [];
        this.previewRows = [];
        this.pasteMode = false;
        this.fileName = '';
    }

    get isUploadDisabled() {
        return this.pasteMode || this.isLocked;
    }

    get isPasteDisabled() {
        return this.uploadedFileSelected || this.isLocked;
    }

    get isClearDisabled() {
        return this.isLocked || (!this.pasteText || this.pasteText.trim().length === 0);
    }

    async handleCreateAndUploadFromPaste() {
        if (!this.pasteText || this.pasteText.trim().length === 0) {
            this.dispatchEvent(new ShowToastEvent({ title: 'Erreur', message: 'Aucune donnée collée.', variant: 'error' }));
            return;
        }
        try {
            // Parse pasted CSV reliably (handles quoted fields, embedded commas, escaped quotes)
            const text = this.pasteText.replace(/\uFEFF/g, '');
            const delimiter = this._detectDelimiter(text);
            const rows = this._parseCSV(text, delimiter);
            if (!rows || rows.length === 0) throw new Error('Aucune ligne valide trouvée');

            // Normalize to comma-delimited UTF-8 CSV for ContentVersion upload
            const normalizedCsv = this._normalizeRowsToCsv(rows, ',');
            const encoder = new TextEncoder();
            const utf8bytes = encoder.encode(normalizedCsv);
            const binary = Array.from(utf8bytes).map(b => String.fromCharCode(b)).join('');
            const base64Data = btoa(binary);

            this.isUploading = true;
            const result = await createContentVersion({ fileName: this.fileName || this.generateFileName(), base64Data: base64Data, parentId: this.recordId });
            const contentVersionId = result.contentVersionId;
            const contentDocumentId = result.contentDocumentId;
            this.Content_Versions_Id = contentVersionId;
            this.Content_Versions_Id_Collection = [contentVersionId];
            this.Content_Document_Ids = [contentDocumentId];
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id', contentVersionId));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id_Collection', [contentVersionId]));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Document_Ids', [contentDocumentId]));
            this.dispatchEvent(new ShowToastEvent({ title: 'Succès', message: 'Données collées chargées : ' + (this.fileName || this.generateFileName()), variant: 'success' }));
            // mark as uploaded so paste area is disabled and filename shown
            this.uploadedFileSelected = true;
            this.isLocked = true; // Lock after successful upload
        } catch (err) {
            this.dispatchEvent(new ShowToastEvent({ title: 'Erreur', message: 'Échec du chargement: ' + (err?.body?.message || err.message || err), variant: 'error' }));
        } finally {
            this.isUploading = false;
        }
    }

    parsePreviewFromText() {
        try {
            const text = this.pasteText ? this.pasteText.replace(/\uFEFF/g, '') : '';
            if (!text || text.trim() === '') { this.headerFields = []; this.previewRows = []; return; }
            const delimiter = this._detectDelimiter(text);
            const rows = this._parseCSV(text, delimiter);
            if (!rows || rows.length === 0) { this.headerFields = []; this.previewRows = []; return; }

            const headerParts = rows[0].map(h => (h || '').trim());
            this.headerFields = headerParts;
            this.Csv_Header_Json = JSON.stringify(headerParts);
            this.dispatchEvent(new FlowAttributeChangeEvent('Csv_Header_Json', this.Csv_Header_Json));

            const preview = [];
            for (let i = 1, rowIndex = 0; i < rows.length && preview.length < this.previewLimit; i++, rowIndex++) {
                const row = rows[i];
                const cells = headerParts.map((_, idx) => ({ id: `r${rowIndex}c${idx}`, value: row[idx] !== undefined ? row[idx] : '' }));
                preview.push({ id: `r${rowIndex}`, cells });
            }
            this.previewRows = preview;
            if (this.previewRows.length && (!this.fileName || this.fileName.trim().length === 0)) {
                this.fileName = this.generateFileName();
            }
        } catch (e) { this.headerFields = []; this.previewRows = []; }
    }

    // helper for template to know whether we have preview to show
    get hasPreview() {
        return Array.isArray(this.previewRows) && this.previewRows.length > 0 && Array.isArray(this.headerFields) && this.headerFields.length > 0;
    }

    // New handler for local file input: read file, preview and upload via Apex so preview is immediate
    async handleLocalFileChange(event) {
        const file = event.target.files && event.target.files[0];
        if (!file) return;
        try {
            this.isUploading = true;
            this.fileName = file.name;
            // read as text for preview
            const text = await new Promise((resolve, reject) => {
                const reader = new FileReader();
                reader.onload = () => resolve(reader.result);
                reader.onerror = () => reject(reader.error);
                reader.readAsText(file, 'UTF-8');
            });
            this.pasteText = text;
            // reuse parsing/normalization to ensure correct CSV handling
            this.parsePreviewFromText();
            const delimiter = this._detectDelimiter(text);
            const rows = this._parseCSV(text, delimiter);
            const normalized = this._normalizeRowsToCsv(rows, ',');
            const encoder = new TextEncoder();
            const utf8bytes = encoder.encode(normalized);
            const binary = Array.from(utf8bytes).map(b => String.fromCharCode(b)).join('');
            const base64Data = btoa(binary);

            const result = await createContentVersion({ fileName: this.fileName || this.generateFileName(), base64Data: base64Data, parentId: this.recordId });
            const contentVersionId = result.contentVersionId;
            const contentDocumentId = result.contentDocumentId;
            this.Content_Versions_Id = contentVersionId;
            this.Content_Versions_Id_Collection = [contentVersionId];
            this.Content_Document_Ids = [contentDocumentId];
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id', contentVersionId));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id_Collection', [contentVersionId]));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Document_Ids', [contentDocumentId]));
            this.uploadedFileSelected = true;
            this.isLocked = true; // Lock after successful upload
            this.dispatchEvent(new ShowToastEvent({ title: 'Succès', message: 'Fichier chargé et prévisualisé : ' + this.fileName, variant: 'success' }));
        } catch (err) {
            this.dispatchEvent(new ShowToastEvent({ title: 'Erreur', message: 'Échec du chargement local: ' + (err?.message || err), variant: 'error' }));
        } finally {
            this.isUploading = false;
        }
    }

    // Returns the download URL from the provided template id
    get templateUrl() {
        const templateId = this.templateContentVersionId;
        if (!templateId) return '';

        // 068 = ContentVersion, 069 = ContentDocument
        if (templateId.startsWith('069')) {
            return '/sfc/servlet.shepherd/document/download/' + templateId;
        }
        return '/sfc/servlet.shepherd/version/download/' + templateId;
    }

    // --- CSV parsing helpers ---
    _detectDelimiter(text) {
        // look at first non-empty line and count delimiters outside quotes
        const firstLineMatch = text.replace(/\r/g, '').split('\n').find(l => l && l.trim() !== '');
        const line = firstLineMatch || '';
        const candidates = [',', '\t', ';'];
        const counts = {};
        for (const ch of candidates) counts[ch] = 0;
        let inQuotes = false;
        for (let i = 0; i < line.length; i++) {
            const ch = line[i];
            if (ch === '"') {
                // handle escaped quotes
                if (inQuotes && line[i+1] === '"') { i++; continue; }
                inQuotes = !inQuotes;
            } else if (!inQuotes && candidates.includes(ch)) {
                counts[ch]++;
            }
        }
        // choose highest count
        let best = ',';
        let bestCount = -1;
        for (const ch of candidates) {
            if (counts[ch] > bestCount) { best = ch; bestCount = counts[ch]; }
        }
        return best;
    }

    _parseCSV(text, delimiter) {
        // Parse CSV text into array of rows (each row is array of fields)
        const rows = [];
        let cur = '';
        let row = [];
        let inQuotes = false;
        for (let i = 0; i < text.length; i++) {
            const ch = text[i];
            const next = text[i+1];
            if (ch === '"') {
                if (inQuotes && next === '"') { cur += '"'; i++; continue; }
                inQuotes = !inQuotes;
                continue;
            }
            if (!inQuotes && ch === delimiter) {
                row.push(cur);
                cur = '';
                continue;
            }
            // handle CRLF and LF as row separator when not in quotes
            if (!inQuotes && ch === '\r' && next === '\n') { row.push(cur); rows.push(row); row = []; cur = ''; i++; continue; }
            if (!inQuotes && (ch === '\n' || ch === '\r')) { row.push(cur); rows.push(row); row = []; cur = ''; continue; }
            cur += ch;
        }
        // push last field
        if (cur !== '' || row.length > 0) { row.push(cur); rows.push(row); }
        return rows.map(r => r.map(f => f.trim()));
    }

    _normalizeRowsToCsv(rows, outDelimiter = ',') {
        const quoteField = (f) => {
            if (f === undefined || f === null) f = '';
            const needsQuote = f.indexOf(outDelimiter) !== -1 || f.indexOf('"') !== -1 || /[\r\n]/.test(f);
            let v = String(f);
            if (v.indexOf('"') !== -1) v = v.replace(/"/g, '""');
            if (needsQuote) v = '"' + v + '"';
            return v;
        };
        return rows.map(r => r.map(quoteField).join(outDelimiter)).join('\r\n');
    }
}