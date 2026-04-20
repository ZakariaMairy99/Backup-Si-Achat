import { LightningElement, wire, track, api } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getOrderFormDetails from '@salesforce/apex/SupplierPortalController.getOrderFormDetails';
import getBCFiles from '@salesforce/apex/SupplierPortalController.getBCFiles';
import createInvoiceFromBC from '@salesforce/apex/SupplierPortalController.createInvoiceFromBC';
import scanInvoiceForPortal from '@salesforce/apex/PortalInvoiceScanV1Service.scanInvoiceForPortal';

// ── Modal step constants ────────────────────────────────────────
const STEP_UPLOAD    = 'upload';
const STEP_VERIFY    = 'verify'; // New step to verify scanned fields
const STEP_ANALYZING = 'analyzing';
const STEP_SUCCESS   = 'success';

// ── AI messages for the success screen ─────────────────────────
const AI_MESSAGES = [
    "J'ai analysé votre document, extrait les informations clés et créé la facture dans Salesforce avec le type « Facture base Bon de Commande ». Elle est maintenant au statut « En cours de création » et associée à ce bon de commande.",
    "Votre facture a été traitée avec succès. J'ai créé l'enregistrement correspondant dans Salesforce au statut « En cours de création ». L'équipe Bel sera notifiée pour la suite du traitement.",
    "Document traité avec succès. La facture a été créée et liée à ce bon de commande au statut « En cours de création ». Vous pouvez suivre son avancement depuis votre portail."
];

const SCANNED_LINE_COLUMNS = [
    { label: 'Libellé produit', fieldName: 'ProductName__c', type: 'text' },
    { label: 'Quantité', fieldName: 'Quantity__c', type: 'number' },
    { label: 'Prix unitaire HT', fieldName: 'UnitPriceHT__c', type: 'number' },
    { label: 'Montant HT', fieldName: 'HTAmount__c', type: 'number' }
];

export default class PortalPurchaseOrderDetail extends NavigationMixin(LightningElement) {
    @track orderForm;
    @track files;
    @track error;
    @track isLoading = true;
    @api recordId;

    // ── Modal state ─────────────────────────────────────────────
    @track showInvoiceModal  = false;
    @track modalStep         = STEP_UPLOAD;
    @track selectedFileName  = '';
    @track selectedFile      = null;
    @track createdInvoiceName = '';
    @track aiMessage         = '';
    
    // ── Invoice Scanned Data ────────────────────────────────────
    @track invoiceData = {
        SupplierInvoiceNumber__c: '',
        InvoiceDate__c: null,
        DateDepot__c: null,
        TotalAmountHT__c: null,
        TotalVATAmount__c: null,
        TotalAmountTTC__c: null
    };
    @track scannedInvoiceLines = [];
    scannedLineColumns = SCANNED_LINE_COLUMNS;

    // Thinking animation steps
    @track activeStep = 0;
    _stepTimer;

    // ── Original wire: page reference ───────────────────────────
    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.recordId = currentPageReference.state.recordId || currentPageReference.state.c__recordId;
            if (!this.recordId && currentPageReference.attributes && currentPageReference.attributes.recordId) {
                this.recordId = currentPageReference.attributes.recordId;
            }
        }
    }

    // ── Original wire: order details ────────────────────────────
    @wire(getOrderFormDetails, { recordId: '$recordId' })
    wiredOrder({ error, data }) {
        this.isLoading = false;
        if (data) {
            const total    = data.TotalCostTTC__c || 0;
            const invoiced = data.TotalTTCAmountInvoiced__c || 0;
            const pct      = total > 0 ? Math.round((invoiced / total) * 100) : 0;

            this.orderForm = {
                Id                          : data.Id,
                Name                        : data.Name,
                CreatedDate                 : data.CreatedDate,
                Status__c                   : data.Status__c,
                TotalCostHT__c              : data.TotalCostHT__c,
                TotalCostVAT__c             : data.TotalCostVAT__c,
                TotalCostTTC__c             : data.TotalCostTTC__c,
                TotalTTCAmountInvoiced__c   : data.TotalTTCAmountInvoiced__c,
                TotalTTCAmountNotInvoiced__c: data.TotalTTCAmountNotInvoiced__c,
                invoicingProgress : pct,
                progressStyle     : `width:${pct}%`,
                statusBadgeClass  : this._statusClass(data.Status__c)
            };
            this.error = undefined;
            console.log('Order Details Loaded:', JSON.stringify(data));
            this.loadFiles();
        } else if (error) {
            this.error = error.body ? error.body.message : error.message;
            this.orderForm = undefined;
            console.error('Error loading order details:', error);
        }
    }

    // ── Original methods ─────────────────────────────────────────
    loadFiles() {
        if (!this.recordId) return;
        getBCFiles({ recordId: this.recordId })
            .then(result => {
                this.files = result.map(file => ({
                    ...file,
                    formattedSize: this.formatBytes(file.ContentSize)
                }));
            })
            .catch(error => {
                console.error('Error loading files:', error);
            });
    }

    formatBytes(bytes, decimals = 2) {
        if (!bytes || bytes === 0) return '0 Bytes';
        const k = 1024;
        const dm = decimals < 0 ? 0 : decimals;
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return parseFloat((bytes / Math.pow(k, i)).toFixed(dm)) + ' ' + sizes[i];
    }

    get hasFiles() {
        return this.files && this.files.length > 0;
    }

    handleBack() {
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: { name: 'Mes_Bons_de_Commande__c' }
        });
    }

    handlePreview(event) {
        const url = event.target.dataset.url;
        if (url) window.open(url, '_blank');
    }

    handleDownload(event) {
        const url = event.target.dataset.url;
        if (url) window.open(url, '_blank');
    }

    // ── Modal getters ────────────────────────────────────────────
    get isStepUpload()    { return this.modalStep === STEP_UPLOAD; }
    get isStepVerify()    { return this.modalStep === STEP_VERIFY; }
    get isStepAnalyzing() { return this.modalStep === STEP_ANALYZING; }
    get isStepSuccess()   { return this.modalStep === STEP_SUCCESS; }

    get step1Class() { return this._stepClass(1); }
    get step2Class() { return this._stepClass(2); }
    get step3Class() { return this._stepClass(3); }
    get step4Class() { return this._stepClass(4); }

    _stepClass(n) {
        if (this.activeStep > n)  return 'thinking-step thinking-step--done';
        if (this.activeStep === n) return 'thinking-step thinking-step--active';
        return 'thinking-step';
    }

    // ── Modal handlers ───────────────────────────────────────────
    handleOpenInvoiceModal() {
        this.modalStep        = STEP_UPLOAD;
        this.selectedFileName = '';
        this.selectedFile     = null;
        this.activeStep       = 0;
        this.showInvoiceModal = true;
    }

    handleCloseModal() {
        this.showInvoiceModal = false;
        clearInterval(this._stepTimer);
    }

    handleUploadClick() {
        const input = this.template.querySelector('.hidden-input');
        if (input) input.click();
    }

    handleFileSelected(event) {
        const file = event.target.files[0];
        if (file) {
            // Keep a conservative client-side size guard to avoid LWR/Apex payload rejection.
            if (file.size > 2800000) {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Fichier trop volumineux',
                    message: 'Le fichier dépasse la taille recommandée pour le scan IA via portail. Utilisez un PDF plus léger (<= 2.8 MB).',
                    variant: 'warning'
                }));
                return;
            }

            this.selectedFile = file;
            this.selectedFileName = file.name;
            this.isLoading = true;
            
            // Lisez le fichier comme Base64 et passez par la classe déjà exposée au portail
            this._readFileAsBase64(file).then(base64Data => {
                const extension = this.selectedFileName.split('.').pop().toLowerCase();

                scanInvoiceForPortal({ base64Data: base64Data, fileExtension: extension })
                    .then(result => {
                        const payload = result?.invoiceData || {};
                        this.invoiceData.SupplierInvoiceNumber__c = payload.SupplierInvoiceNumber__c || '';
                        this.invoiceData.InvoiceDate__c = payload.InvoiceDate__c || null;
                        this.invoiceData.DateDepot__c = payload.DateDepot__c || null;
                        this.invoiceData.TotalAmountHT__c = this._toDecimalOrNull(payload.TotalAmountHT__c);
                        this.invoiceData.TotalVATAmount__c = this._toDecimalOrNull(payload.TotalVATAmount__c);
                        this.invoiceData.TotalAmountTTC__c = this._toDecimalOrNull(payload.TotalAmountTTC__c);
                        this.scannedInvoiceLines = Array.isArray(result?.scannedLinesData) ? result.scannedLinesData : [];

                        // LOG LE TEXTE BRUT DANS LA CONSOLE DU NAVIGATEUR
                        console.log('--- RESULTAT EXTRACTION ---', result);
                        console.log('--- DEBUT DU TEXTE BRUT OCR ---');
                        console.log(result?.rawText || '');
                        console.log('--- FIN DU TEXTE BRUT OCR ---');

                        const warnings = Array.isArray(result?.warnings) ? result.warnings : [];
                        if (warnings.length > 0) {
                            this.dispatchEvent(new ShowToastEvent({
                                title: 'Scan partiel',
                                message: warnings.join(' | '),
                                variant: 'warning'
                            }));
                        }
                        
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Succès',
                            message: 'Données extraites du document avec succès.',
                            variant: 'success'
                        }));
                        
                        this.modalStep = STEP_VERIFY;
                    })
                    .catch(error => {
                        // LOG précis de l'erreur Apex Aura pour voir pourquoi elle a crashé
                        console.error('--- ERREUR APEX EXACTE ---', JSON.stringify(error));

                        const rawMsg = error?.body?.message || error?.message || 'L\'analyse du document a échoué.';
                        let userMsg = rawMsg;

                        if (rawMsg && rawMsg.includes('Apex request is invalid')) {
                            userMsg = 'Scan indisponible: vérifiez l\'accès Apex du profil portail à la classe PortalInvoiceScanV1Service et réduisez la taille du PDF.';
                        }
                        
                        this.modalStep = STEP_VERIFY;
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Extraction IA indisponible',
                            message: userMsg,
                            variant: 'warning'
                        }));
                    })
                    .finally(() => {
                        this.isLoading = false;
                    });
            }).catch(e => {
                console.error('File reading error:', e);
                this.isLoading = false;
            });
        }
    }

    _parseInvoiceFieldsFromRawText(rawText) {
        const text = (rawText || '').replace(/\r/g, '\n');
        const normalizedText = text
            .replace(/Tota\s+I/gi, 'Total')
            .replace(/\(OH\)/gi, '(DH)');

        const result = {
            SupplierInvoiceNumber__c: '',
            DateDepot__c: null,
            TotalAmountHT__c: null,
            TotalVATAmount__c: null,
            TotalAmountTTC__c: null
        };

        // Numéro facture
        const inv = normalizedText.match(/Factur\w*\s*n(?:[°ºo]|o)?\s*[:\-]?\s*([A-Z0-9][A-Z0-9\-/]+)/i)
            || normalizedText.match(/N[°ºo]\s*Factur\w*\s*[:\-]?\s*([A-Z0-9][A-Z0-9\-/]+)/i)
            || normalizedText.match(/Facture\s*[:\-]?\s*([A-Z0-9]+\/[A-Z0-9]+)/i);
        if (inv && inv[1] && !/^(CLIENT|DATE|ATLAS|BC)$/i.test(inv[1].trim())) {
            result.SupplierInvoiceNumber__c = inv[1].trim();
        }

        // Date
        const dateMatch = normalizedText.match(/Date\s*[:\-]?\s*(\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4})/i);
        if (dateMatch && dateMatch[1]) {
            const parts = dateMatch[1].replace(/-/g, '/').split('/');
            if (parts.length === 3) {
                let dd = parts[0].trim();
                let mm = parts[1].trim();
                let yyyy = parts[2].trim();
                if (dd.length === 1) dd = `0${dd}`;
                if (mm.length === 1) mm = `0${mm}`;
                if (yyyy.length === 2) yyyy = `20${yyyy}`;
                result.DateDepot__c = `${yyyy}-${mm}-${dd}`;
            }
        }

        const parseAmount = (labelRegex) => {
            const m = normalizedText.match(labelRegex);
            if (!m || !m[1]) return null;
            let v = m[1].replace(/\s/g, '').replace(/,/g, '.');
            // garder uniquement le dernier point comme décimal
            const chunks = v.split('.');
            if (chunks.length > 2) {
                const dec = chunks.pop();
                v = `${chunks.join('')}.${dec}`;
            }
            const n = Number(v);
            return Number.isFinite(n) ? n : null;
        };

        const extractNumericValues = (sourceText) => {
            const values = [];
            const re = /(?:\d{1,3}(?:[\s\.,]\d{3})+|\d{3,7})(?:[\.,]\d{1,2})?/g;
            let m;
            while ((m = re.exec(sourceText)) !== null) {
                let raw = m[0].replace(/\s/g, '').replace(/,/g, '.');
                const pieces = raw.split('.');
                if (pieces.length > 2) {
                    const dec = pieces.pop();
                    raw = `${pieces.join('')}.${dec}`;
                }
                const num = Number(raw);
                if (Number.isFinite(num)) {
                    values.push(num);
                }
            }
            return values;
        };

        const inferAmountsFromTable = () => {
            const tableAnchor = normalizedText.search(/Total\s*HT/i);
            if (tableAnchor < 0) return;
            const tableBlock = normalizedText.slice(tableAnchor, tableAnchor + 800);
            const nums = extractNumericValues(tableBlock)
                .filter((n) => n > 100 && n < 10000000);
            if (!nums.length) return;

            const sorted = [...nums].sort((a, b) => a - b);
            const ttcCandidate = sorted[sorted.length - 1];

            if (result.TotalAmountTTC__c == null) {
                result.TotalAmountTTC__c = ttcCandidate;
            }

            // Cherche un couple (HT, TVA) tel que HT + TVA = TTC
            for (let i = 0; i < nums.length; i += 1) {
                for (let j = 0; j < nums.length; j += 1) {
                    const a = nums[i];
                    const b = nums[j];
                    if (Math.abs((a + b) - result.TotalAmountTTC__c) < 0.01) {
                        result.TotalAmountHT__c = Math.max(a, b);
                        result.TotalVATAmount__c = Math.min(a, b);
                        return;
                    }
                }
            }

            // Fallback simple: HT = 2e plus grande valeur, TVA = TTC - HT
            if (result.TotalAmountHT__c == null && sorted.length >= 2) {
                result.TotalAmountHT__c = sorted[sorted.length - 2];
            }
            if (result.TotalVATAmount__c == null && result.TotalAmountHT__c != null && result.TotalAmountTTC__c != null) {
                result.TotalVATAmount__c = Number((result.TotalAmountTTC__c - result.TotalAmountHT__c).toFixed(2));
            }
        };

        result.TotalAmountHT__c = parseAmount(/Total\s*H[T7]\s*[:\-]?\s*([\d\s\.,]+)/i)
            || parseAmount(/Total\s*H[T7][^\d]{0,80}(\d[\d\s\.,]*)/i);
        result.TotalVATAmount__c = parseAmount(/TVA\s*\d{1,2}%\s*[:\-]?\s*([\d\s\.,]+)/i)
            || parseAmount(/^\s*TVA[^\n\r]*?(\d[\d\s\.,]*)\s*(?:DH)?\s*$/im)
            || parseAmount(/TVA\s*[:\-]?\s*([\d\s\.,]+)/i)
            || parseAmount(/TVA[^\d]{0,80}(\d[\d\s\.,]*)/i);
        result.TotalAmountTTC__c = parseAmount(/Total\s*TTC\s*[:\-]?\s*([\d\s\.,]+)/i)
            || parseAmount(/Net\s*[aà]\s*payer\s*[:\-]?\s*([\d\s\.,]+)/i)
            || parseAmount(/Total\s+([\d\s\.,]+)(?:\s*D[Hh])?/i);

        // Si un champ manque, inférer à partir du bloc tableau de la facture.
        if (result.TotalAmountHT__c == null || result.TotalVATAmount__c == null || result.TotalAmountTTC__c == null) {
            inferAmountsFromTable();
        }

        if (result.TotalVATAmount__c == null && result.TotalAmountHT__c != null && result.TotalAmountTTC__c != null) {
            result.TotalVATAmount__c = Number((result.TotalAmountTTC__c - result.TotalAmountHT__c).toFixed(2));
        }

        return result;
    }

    _parseInvoiceLinesFromRawText(rawText) {
        const text = (rawText || '').replace(/\r/g, '\n');
        const normalized = text
            .replace(/\t+/g, ' ')
            .replace(/ +/g, ' ')
            .replace(/D[Hh]/g, 'DH');

        const headerMatch = normalized.match(/Qt[ée]\s+Description\s+Prix\s+unitaire\s*\(DH\)\s+Total\s*\(DH\)/i);
        if (!headerMatch) return [];

        const start = headerMatch.index + headerMatch[0].length;
        const tail = normalized.slice(start);
        const endMatch = tail.match(/\n\s*Total\s*HT\b/i);
        const tableBlock = endMatch ? tail.slice(0, endMatch.index) : tail;

        const lines = tableBlock
            .split('\n')
            .map((l) => l.trim())
            .filter((l) => l.length > 0);

        const parsedLines = [];
        lines.forEach((line, index) => {
            const m = line.match(/^(\d+(?:[\.,]\d+)?)\s+(.+?)\s+(\d[\d\s\.,]*)\s+(\d[\d\s\.,]*)$/);
            if (!m) return;

            const qty = this._toDecimalOrNull(m[1]);
            const product = (m[2] || '').trim();
            let unitPrice = this._toDecimalOrNull(m[3]);
            let htAmount = this._toDecimalOrNull(m[4]);

            // Fallback: OCR peut rater une colonne; on déduit la valeur manquante.
            if (qty !== null && qty > 0) {
                if (unitPrice === null && htAmount !== null) {
                    unitPrice = Number((htAmount / qty).toFixed(2));
                } else if (htAmount === null && unitPrice !== null) {
                    htAmount = Number((unitPrice * qty).toFixed(2));
                }
            }

            if (!product || qty === null || unitPrice === null || htAmount === null) return;

            parsedLines.push({
                Id: `SCAN_${index + 1}`,
                ProductName__c: product,
                Quantity__c: qty,
                UnitPriceHT__c: unitPrice,
                HTAmount__c: htAmount
            });
        });

        return parsedLines;
    }

    handleInvoiceFieldChange(event) {
        const field = event.target.dataset.field;
        this.invoiceData[field] = event.target.value;
    }

    handleAnalyzeInvoice() {
        this.modalStep  = STEP_ANALYZING;
        this.activeStep = 1;

        // Start step animation to show progress
        const delays = [0, 900, 1800];
        delays.forEach((delay, i) => {
            setTimeout(() => { 
                if (this.modalStep === STEP_ANALYZING) {
                    this.activeStep = i + 1; 
                }
            }, delay);
        });

        // Lancer la vraie création de facture dans Salesforce.
        setTimeout(() => {
            if (this.modalStep === STEP_ANALYZING) {
                this.activeStep = 4;
                this._submitInvoice();
            }
        }, 2600);
    }

    _readFileAsBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                const result = reader.result;
                // Protection contre les très gros fichiers ou le manque de format
                if (!result || !result.includes(',')) {
                    reject('Le fichier n\'a pas pu être lu en base64.');
                    return;
                }
                const base64Str = result.split(',')[1];
                
                // Limite technique de taille Apex (Aura Payload)
                // LWR + appel Apex peuvent échouer avant 4MB selon l'overhead JSON/session.
                // On reste conservateur pour éviter "The Apex request is invalid".
                if (base64Str.length > 2500000) {
                    reject('Le fichier est trop volumineux pour l\'extraction automatique. Veuillez remplir les champs manuellement.');
                    return;
                }
                resolve(base64Str);
            };
            reader.onerror = error => reject(error);
            reader.readAsDataURL(file);
        });
    }

    /*_submitInvoice() {
        createInvoiceFromBC({ orderFormId: this.recordId })
            .then(result => {
                // Apex returns a Map<String,Object> — keys accessible directly
                this.createdInvoiceName = result.Name || ('FAC-' + Math.floor(10000 + Math.random() * 90000));
                this.aiMessage = AI_MESSAGES[Math.floor(Math.random() * AI_MESSAGES.length)];
                this.modalStep = STEP_SUCCESS;
            })
            .catch(error => {
                console.error('createInvoiceFromBC error:', error);
                // Show error message in success screen so user knows what happened
                this.createdInvoiceName = '—';
                this.aiMessage = error.body?.message || 'Une erreur est survenue lors de la création de la facture. Veuillez contacter l\'équipe Bel.';
                this.modalStep = STEP_SUCCESS;
            });
    }*/
  


// ── Bouton PDF : télécharge le 1er fichier PDF du BC ──────────────
handleDownloadBCPdf() {
    if (this.files && this.files.length > 0) {
        const pdfFile = this.files.find(f => f.FileExtension?.toLowerCase() === 'pdf');
        const target  = pdfFile || this.files[0];
        if (target?.pdfDownloadUrl) {
            window.open(target.pdfDownloadUrl, '_blank');
        }
    } else {
        // Charger les fichiers si pas encore fait, puis télécharger
        getBCFiles({ recordId: this.recordId })
            .then(result => {
                if (result && result.length > 0) {
                    const f = result.find(f => f.FileExtension?.toLowerCase() === 'pdf') || result[0];
                    if (f?.pdfDownloadUrl) window.open(f.pdfDownloadUrl, '_blank');
                }
            });
    }
}

//  ────────────────────────────────────
_submitInvoice() {
    if (!this.selectedFile) {
        this.modalStep = STEP_VERIFY;
        this.dispatchEvent(new ShowToastEvent({
            title: 'Fichier manquant',
            message: 'Aucun fichier sélectionné.',
            variant: 'error'
        }));
        return;
    }

    const reader = new FileReader();
    reader.onload = () => {
        // Extraire le base64 pur (sans le préfixe "data:...;base64,")
        const base64 = reader.result.split(',')[1];

        createInvoiceFromBC({
            orderFormId : this.recordId,
            fileName    : this.selectedFileName,
            base64Data  : base64,
            mimeType    : this.selectedFile.type,
            extractedInvoiceNumber: this.invoiceData.SupplierInvoiceNumber__c,
            extractedDateDepot: this.invoiceData.InvoiceDate__c || null,
            extractedTotalAmountHT: this._toDecimalOrNull(this.invoiceData.TotalAmountHT__c),
            extractedTotalVATAmount: this._toDecimalOrNull(this.invoiceData.TotalVATAmount__c),
            extractedTotalAmountTTC: this._toDecimalOrNull(this.invoiceData.TotalAmountTTC__c),
            scannedLinesData: this.scannedInvoiceLines
        })
        .then(result => {
            this.createdInvoiceName = result.Name || ('FAC-' + Math.floor(10000 + Math.random() * 90000));
            this.aiMessage = AI_MESSAGES[Math.floor(Math.random() * AI_MESSAGES.length)];
            this.modalStep = STEP_SUCCESS;
        })
        .catch(error => {
            console.error('createInvoiceFromBC error:', error);
            this.modalStep = STEP_VERIFY;
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur de création',
                message: error.body?.message || 'Une erreur est survenue lors de la création de la facture.',
                variant: 'error'
            }));
        });
    };
    reader.readAsDataURL(this.selectedFile);
}

    _showSuccessWithError(msg) {
        this.createdInvoiceName = '—';
        this.aiMessage = msg;
        this.modalStep = STEP_SUCCESS;
    }

    _toDecimalOrNull(value) {
        if (value === null || value === undefined || value === '') {
            return null;
        }
        const normalized = String(value).replace(/\s/g, '').replace(',', '.');
        const parsed = Number(normalized);
        return Number.isFinite(parsed) ? parsed : null;
    }

    // ── Private helpers ──────────────────────────────────────────
    _statusClass(status) {
        const map = {
            'Envoyé'                   : 'status-pill status-pill--envoye',
            'Réceptionné'              : 'status-pill status-pill--receptionne',
            'Partiellement Réceptionné': 'status-pill status-pill--partiellement',
            'Annulé'                   : 'status-pill status-pill--annule',
            'Payé'                     : 'status-pill status-pill--paye',
        };
        return map[status] || 'status-pill status-pill--default';
    }
}