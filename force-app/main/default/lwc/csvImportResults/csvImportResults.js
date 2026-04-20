import { LightningElement, api, track } from 'lwc';
import { FlowNavigationFinishEvent } from 'lightning/flowSupport';


export default class CsvImportResults extends LightningElement {
    @api successCount = 0;
    @api failureCount = 0;
    @api totalCount = 0;
    // Object API name used to build record view URLs (defaults to Budget__c for this flow)
    @api targetObjectApiName = 'Budget__c';
    
    _errorsJson = '[]';
    @api
    get errorsJson() {
        return this._errorsJson;
    }
    set errorsJson(value) {
        this._errorsJson = value || '[]';
        this.parseErrors();
    }

    _successRowsJson = '[]';
    @api
    get successRowsJson() {
        return this._successRowsJson;
    }
    set successRowsJson(value) {
        this._successRowsJson = value || '[]';
        this.parseSuccessRows();
    }

    _failedRowsJson = '[]';
    @api
    get failedRowsJson() {
        return this._failedRowsJson;
    }
    set failedRowsJson(value) {
        this._failedRowsJson = value || '[]';
        this.parseFailedRows();
    }

    _headersJson = '[]';
    @api
    get headersJson() {
        return this._headersJson;
    }
    set headersJson(value) {
        this._headersJson = value || '[]';
        this.parseHeaders();
    }

    @track errors = [];
    @track successRows = [];
    @track failedRows = [];
    @track parsedOnce = false;
    @track headers = [];

    connectedCallback() {
        this.parseErrors();
        this.parseSuccessRows();
        this.parseFailedRows();
        this.parseHeaders();
    }

    parseErrors() {
        if (!this._errorsJson || this._errorsJson === '[]') {
            this.errors = [];
            return;
        }

        try {
            const parsed = JSON.parse(this._errorsJson);
            if (Array.isArray(parsed)) {
                this.errors = parsed.map((err, idx) => ({
                    id: `error-${idx}`,
                    line: err.line || idx + 1,
                    message: err.message || err.error || err || "Erreur inconnue",
                    details: err.details || ''
                }));
                this.parsedOnce = true;
            }
        } catch (e) {
            // eslint-disable-next-line no-console
            console.error('Failed to parse errors JSON', e);
            this.errors = [];
        }
    }

    parseSuccessRows() {
        if (!this._successRowsJson || this._successRowsJson === '[]') {
            this.successRows = [];
            return;
        }

        try {
            const parsed = JSON.parse(this._successRowsJson);
            if (Array.isArray(parsed)) {
                this.successRows = parsed.map((row, idx) => ({
                    id: `success-${idx}`,
                    lineNumber: row.lineNumber,
                    recordId: row.recordId,
                    status: row.status || 'inserted',
                    // Build a relative Lightning URL for the record view page
                    url: `/lightning/r/${this.targetObjectApiName}/${row.recordId}/view`
                }));
            }
        } catch (e) {
            // eslint-disable-next-line no-console
            console.error('Failed to parse success rows JSON', e);
            this.successRows = [];
        }
    }

    parseFailedRows() {
        if (!this._failedRowsJson || this._failedRowsJson === '[]') {
            this.failedRows = [];
            return;
        }

        try {
            const parsed = JSON.parse(this._failedRowsJson);
                if (Array.isArray(parsed)) {
                this.failedRows = parsed.map((row, idx) => ({
                    id: `failed-${idx}`,
                    lineNumber: row.lineNumber,
                    errors: Array.isArray(row.errors) ? row.errors.join(', ') : (row.errors || 'Unknown error'),
                    status: row.status || 'failed',
                    // preserve original row data/raw line for CSV export
                    rowData: row.rowData || {},
                    rawLine: row.rawLine || ''
                }));
            }
        } catch (e) {
            // eslint-disable-next-line no-console
            console.error('Failed to parse failed rows JSON', e);
            this.failedRows = [];
        }
    }

    parseHeaders() {
        this.headers = [];
        if (!this._headersJson || this._headersJson === '[]') return;
        try {
            const parsed = JSON.parse(this._headersJson);
            if (Array.isArray(parsed)) this.headers = parsed;
        } catch (e) {
            // eslint-disable-next-line no-console
            console.error('Failed to parse headers JSON', e);
            this.headers = [];
        }
    }

    handleExportFailed() {
        if (!this.hasFailedRows) return;

        try {
            // derive headers: prefer provided headersJson, otherwise from first failed row's rowData keys
            let hdrs = Array.isArray(this.headers) && this.headers.length ? this.headers.slice() : [];
            if ((!hdrs || hdrs.length === 0) && this.failedRows && this.failedRows.length > 0) {
                const fr = this.failedRows[0];
                if (fr && fr.rowData) hdrs = Object.keys(fr.rowData || {});
            }
            if (!hdrs || hdrs.length === 0) {
                return;
            }

            // Auto-detect separator: prefer semicolon if it's more common in headers/raw sample, otherwise comma
            const countChar = (str, ch) => (str && str.split(ch).length - 1) || 0;
            const sampleRaw = (this.failedRows && this.failedRows.length && this.failedRows[0].rawLine) ? this.failedRows[0].rawLine : '';
            const totalSemis = hdrs.map(h => countChar(h, ';')).reduce((a,b)=>a+b,0) + countChar(sampleRaw, ';');
            const totalCommas = hdrs.map(h => countChar(h, ',')).reduce((a,b)=>a+b,0) + countChar(sampleRaw, ',');
            const sep = totalSemis > totalCommas ? ';' : ',';
            
            const escapeCell = (val) => {
                if (val === null || val === undefined) return '';
                let s = String(val);
                if (s.indexOf('"') >= 0) s = s.replace(/"/g, '""');
                if (s.indexOf(sep) >= 0 || s.indexOf('\n') >= 0 || s.indexOf('"') >= 0) s = '"' + s + '"';
                return s;
            };

            // Parse a CSV line into fields
            const parseLineToFields = (line) => {
                const fields = [];
                if (line === null || line === undefined) return fields;
                let cur = '';
                let inQuotes = false;
                for (let i = 0; i < line.length; i++) {
                    const ch = line[i];
                    if (ch === '"') {
                        if (inQuotes && i + 1 < line.length && line[i+1] === '"') {
                            cur += '"';
                            i++;
                        } else {
                            inQuotes = !inQuotes;
                        }
                    } else if ((ch === ',' || ch === ';') && !inQuotes) {
                        fields.push(cur);
                        cur = '';
                    } else {
                        cur += ch;
                    }
                }
                fields.push(cur);
                return fields;
            };

            // Build CSV content
            const lines = [];
            const headerLine = hdrs.concat(['ImportError']);
            lines.push(headerLine.map(h => escapeCell(h)).join(sep));

            for (const fr of this.failedRows) {
                const rowData = fr.rowData || null;
                let rowValues = [];
                if (rowData && Object.keys(rowData).length > 0) {
                    rowValues = hdrs.map(h => escapeCell(rowData[h]));
                } else if (fr.rawLine) {
                    const parsedFields = parseLineToFields(fr.rawLine || '');
                    rowValues = hdrs.map((h, i) => escapeCell(parsedFields[i] !== undefined ? parsedFields[i] : ''));
                } else {
                    rowValues = hdrs.map(() => '');
                }
                rowValues.push(escapeCell(fr.errors || ''));
                lines.push(rowValues.join(sep));
            }

            const csvContent = '\uFEFF' + lines.join('\r\n');
            
            const time = new Date().toISOString().replace(/[:.]/g, '-').substring(0, 19);
            const fileName = `failed_rows_export_${time}.csv`;

            // Use msSaveOrOpenBlob for IE/Edge legacy
            if (window.navigator && window.navigator.msSaveOrOpenBlob) {
                const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
                window.navigator.msSaveOrOpenBlob(blob, fileName);
            } else {
                // Prefer Blob + Object URL for broadest compatibility (Safari/macOS, Chrome, Firefox)
                try {
                    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
                    const url = (window.URL || window.webkitURL).createObjectURL(blob);

                    const link = document.createElement('a');
                    link.href = url;
                    link.download = fileName;
                    link.style.display = 'none';
                    document.body.appendChild(link);
                    link.click();
                    document.body.removeChild(link);

                    // release object URL
                    setTimeout(() => { try { (window.URL || window.webkitURL).revokeObjectURL(url); } catch (e) {/* ignore */} }, 1000);
                } catch (e) {
                    // As a fallback, use a data URL (older WebViews) or open in a new window so user can save manually
                    try {
                        const encodedContent = encodeURIComponent(csvContent);
                        const dataUrl = 'data:text/csv;charset=utf-8,' + encodedContent;
                        const link = document.createElement('a');
                        link.href = dataUrl;
                        link.download = fileName;
                        link.style.display = 'none';
                        document.body.appendChild(link);
                        link.click();
                        document.body.removeChild(link);
                    } catch (err2) {
                        const newWin = window.open('', '_blank');
                        if (newWin) {
                            newWin.document.write('<pre>' + csvContent.replace(/</g, '&lt;') + '</pre>');
                            newWin.document.title = fileName;
                        } else {
                            // Last resort: prompt user to copy the content
                            // eslint-disable-next-line no-alert
                            alert('Unable to download the CSV file automatically. Please copy the CSV content manually.');
                        }
                    }
                }
            }
        } catch (err) {
            // eslint-disable-next-line no-console
            console.error('Export failed:', err);
        }
    }

    get hasErrors() {
        return this.errors && this.errors.length > 0;
    }

    get hasSuccessRows() {
        return this.successRows && this.successRows.length > 0;
    }

    get hasFailedRows() {
        return this.failedRows && this.failedRows.length > 0;
    }

    get successVariant() {
        return this.successCount > 0 ? 'success' : 'warning';
    }

    get failureVariant() {
        return this.failureCount > 0 ? 'error' : 'success';
    }

    get hasData() {
        return this.totalCount > 0;
    }

    get successPercentage() {
        if (this.totalCount === 0) return 0;
        return Math.round((this.successCount / this.totalCount) * 100);
    }

    handleFinishClick() {
        this.dispatchEvent(new FlowNavigationFinishEvent());
    }

    get cardClass() {
        // when no data, render a compact card to avoid large empty whitespace
        return this.hasData ? 'custom-card' : 'custom-card compact';
    }
}