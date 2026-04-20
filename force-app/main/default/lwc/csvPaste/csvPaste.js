import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { FlowAttributeChangeEvent } from 'lightning/flowSupport';
import createContentVersion from '@salesforce/apex/UploadController.createContentVersion';

export default class CsvPaste extends LightningElement {
    @api recordId;
    // Flow output properties (will be updated and dispatched via FlowAttributeChangeEvent)
    @api Content_Versions_Id;
    @api Content_Versions_Id_Collection = [];
    @api Content_Document_Ids = [];
    // JSON string of header columns (output to Flow)
    @api Csv_Header_Json;
    @track csvText = '';
    @api fileName = 'pasted.csv';
    @track isUploading = false;
    @track encodingError = false;
    @track errorMessage = '';
    @track headerFields = [];
    @track previewRows = [];
    @track previewLimit = 50;

    handleTextChange(event) {
        this.csvText = event.target.value;
        this.encodingError = false;
        this.errorMessage = '';
        this.parsePreviewFromText();
    }

    connectedCallback() {
        // build preview if csvText prefilled
        if (this.csvText && this.csvText.trim().length) this.parsePreviewFromText();
    }

    handleFileNameChange(event) {
        this.fileName = event.target.value || 'pasted.csv';
    }

    handleClear() {
        this.csvText = '';
        this.fileName = 'pasted.csv';
        this.encodingError = false;
        this.errorMessage = '';
    }

    async handleCreateAndUpload() {
        this.encodingError = false;
        this.errorMessage = '';

        if (!this.csvText || this.csvText.trim().length === 0) {
            this.encodingError = true;
            this.errorMessage = 'Aucune donnée collée.';
            return;
        }

        try {
            // Normalize pasted text into CSV (detect tabs/commas/semicolons)
            const text = this.csvText.replace(/\uFEFF/g, ''); // strip BOM if present

            const lines = text.split(/\r\n|\n|\r/).filter(l => l !== undefined);
            // find first non-empty line index
            let firstNonEmpty = 0;
            while (firstNonEmpty < lines.length && lines[firstNonEmpty].trim() === '') firstNonEmpty++;
            if (firstNonEmpty >= lines.length) {
                this.encodingError = true;
                this.errorMessage = 'Aucune ligne valide trouvée dans les données collées.';
                return;
            }

            const headerLine = lines[firstNonEmpty];
            // detect delimiter by counting occurrences in header
            const count = (ch, str) => (str.match(new RegExp(ch, 'g')) || []).length;
            const tabCount = count('\t', headerLine);
            const commaCount = count(',', headerLine);
            const semiCount = count(';', headerLine);
            let delimiter = ',';
            if (tabCount >= Math.max(commaCount, semiCount) && tabCount > 0) delimiter = '\t';
            else if (semiCount > commaCount) delimiter = ';';

            // parse and normalize each line into CSV (comma separated, quoting fields as needed)
            const normalizeField = (f) => {
                if (f === undefined || f === null) f = '';
                f = f.trim();
                // escape double quotes
                if (f.indexOf('"') !== -1) f = f.replace(/"/g, '""');
                // if contains comma or quote or newline, wrap in quotes
                if (f.indexOf(',') !== -1 || f.indexOf('"') !== -1 || /[\r\n]/.test(f)) {
                    f = '"' + f + '"';
                }
                return f;
            };

            const normalizedLines = [];
            for (let i = firstNonEmpty; i < lines.length; i++) {
                const raw = lines[i];
                // skip trailing empty lines
                if (raw.trim() === '') continue;
                const parts = delimiter === '\t' ? raw.split('\t') : raw.split(delimiter);
                const normParts = parts.map(normalizeField);
                normalizedLines.push(normParts.join(','));
            }

            const normalizedCsv = normalizedLines.join('\r\n');

            // Extract header array for Flow (from first normalized line)
            const firstNormalized = normalizedLines.length ? normalizedLines[0] : '';
            // split CSV header into fields (naive split respecting quotes)
            const parseCsvLine = (line) => {
                const res = [];
                if (!line) return res;
                let cur = '';
                let inQuotes = false;
                for (let j = 0; j < line.length; j++) {
                    const ch = line[j];
                    if (ch === '"') {
                        if (inQuotes && j + 1 < line.length && line[j+1] === '"') { cur += '"'; j++; }
                        else { inQuotes = !inQuotes; }
                    } else if (ch === ',' && !inQuotes) {
                        res.push(cur);
                        cur = '';
                    } else { cur += ch; }
                }
                res.push(cur);
                return res.map(s => s.trim());
            };

            const headerFields = parseCsvLine(firstNormalized).map(h => h.replace(/^"|"$/g, '').trim());
            // set preview/header for Flow/UI
            this.headerFields = headerFields;
            this.Csv_Header_Json = JSON.stringify(headerFields);
            this.dispatchEvent(new FlowAttributeChangeEvent('Csv_Header_Json', this.Csv_Header_Json));

            // Convert normalized CSV string to base64
            const encoder = new TextEncoder();
            const utf4bytes = encoder.encode(normalizedCsv);
            const binary = Array.from(utf4bytes).map(b => String.fromCharCode(b)).join('');
            const base64Data = btoa(binary);

            this.isUploading = true;
            const result = await createContentVersion({ fileName: this.fileName, base64Data: base64Data, parentId: this.recordId });

            const contentVersionId = result.contentVersionId;
            const contentDocumentId = result.contentDocumentId;

            // Dispatch Flow attribute changes to emulate file upload
                // Set both single and collection-style outputs for Flow compatibility
                this.Content_Versions_Id = [contentVersionId];
                this.Content_Versions_Id_Collection = [contentVersionId];
                this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id', [contentVersionId]));
                this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id_Collection', [contentVersionId]));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Document_Ids', [contentDocumentId]));

            this.dispatchEvent(new ShowToastEvent({ title: 'Succès', message: 'Fichier collé chargé : ' + this.fileName, variant: 'success' }));
        } catch (err) {
            console.error('Upload error', err);
            this.encodingError = true;
            this.errorMessage = 'Échec du chargement : ' + (err?.body?.message || err.message || err);
            this.dispatchEvent(new ShowToastEvent({ title: 'Erreur', message: this.errorMessage, variant: 'error' }));
        } finally {
            this.isUploading = false;
        }
    }

    // Parse pasted text to preview header + rows (no upload)
    parsePreviewFromText() {
        try {
            const text = this.csvText ? this.csvText.replace(/\uFEFF/g, '') : '';
            const lines = text.split(/\r\n|\n|\r/).filter(l => l !== undefined);
            let firstNonEmpty = 0;
            while (firstNonEmpty < lines.length && lines[firstNonEmpty].trim() === '') firstNonEmpty++;
            if (firstNonEmpty >= lines.length) {
                this.headerFields = [];
                this.previewRows = [];
                this.Csv_Header_Json = '';
                this.dispatchEvent(new FlowAttributeChangeEvent('Csv_Header_Json', this.Csv_Header_Json));
                return;
            }
            const headerLine = lines[firstNonEmpty];
            const count = (ch, str) => (str.match(new RegExp(ch, 'g')) || []).length;
            const tabCount = count('\t', headerLine);
            const commaCount = count(',', headerLine);
            const semiCount = count(';', headerLine);
            let delimiter = ',';
            if (tabCount >= Math.max(commaCount, semiCount) && tabCount > 0) delimiter = '\t';
            else if (semiCount > commaCount) delimiter = ';';

            const splitLine = (raw) => {
                // basic split not handling quotes fully, suitable for Excel/Sheets paste
                return delimiter === '\t' ? raw.split('\t') : raw.split(delimiter);
            };

            const headerParts = splitLine(headerLine).map(h => (h || '').trim());
            this.headerFields = headerParts;
            this.Csv_Header_Json = JSON.stringify(headerParts);
            this.dispatchEvent(new FlowAttributeChangeEvent('Csv_Header_Json', this.Csv_Header_Json));

            const rows = [];
            let rowIndex = 0;
            for (let i = firstNonEmpty + 1; i < lines.length && rows.length < this.previewLimit; i++) {
                const raw = lines[i];
                if (raw.trim() === '') continue;
                const parts = splitLine(raw).map(p => (p || '').trim());
                // build cell objects with stable ids
                const cells = headerParts.map((_, idx) => ({ id: `r${rowIndex}c${idx}`, value: parts[idx] !== undefined ? parts[idx] : '' }));
                rows.push({ id: `r${rowIndex}`, cells });
                rowIndex++;
            }
            this.previewRows = rows;
        } catch (e) {
            this.headerFields = [];
            this.previewRows = [];
        }
    }
}