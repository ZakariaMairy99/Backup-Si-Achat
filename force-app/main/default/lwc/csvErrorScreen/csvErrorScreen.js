import { LightningElement, api, track } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';

export default class CsvErrorScreen extends LightningElement {
    @api title = 'Échec de l\'importation';
    @api message = 'Des erreurs se sont produites lors du processus d\'importation CSV.';
    @api successCount = 0;
    @api totalCount = 0;
    
    _errorsJson = '[]';
    @api
    get errorsJson() {
        return this._errorsJson;
    }
    set errorsJson(value) {
        this._errorsJson = value || '[]';
        this.parseErrors();
    }

    @track errors = [];

    connectedCallback() {
        this.parseErrors();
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
                    line: err.line || (idx + 1),
                    message: err.message || err.error || 'Erreur inconnue',
                    details: err.details || err.field || ''
                }));
            }
        } catch (e) {
            // eslint-disable-next-line no-console
            console.error('Failed to parse errors JSON', e);
            this.errors = [];
        }
    }

    get hasErrors() {
        return this.errors && this.errors.length > 0;
    }

    get errorCount() {
        return this.errors.length;
    }
    handleCloseClick() {
        // Navigate back in the flow so the user can re-upload or correct the file
        this.dispatchEvent(new FlowNavigationNextEvent());
    }
}