import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getGrilleData from '@salesforce/apex/grilleNotationController.getGrilleData';
import saveNotes     from '@salesforce/apex/grilleNotationController.saveNotes';

const VIEW_CARDS = 'cards';
const VIEW_RESUME = 'resume';

export default class GrilleNotation extends LightningElement {

    @api recordId; // Id du Commission_Ouverture__c

    @track currentView      = VIEW_CARDS;
    @track isLoading        = false;
    @track hasError         = false;
    @track errorMessage     = '';

    // Données de la grille
    @track commissionNom    = '';
    @track appelOffresNom   = '';
    @track recordTypeName   = '';  // Record Type de la commission (Depouillement_technique, Depouillement_financier)
    @track fournisseurs     = [];  // [{ soumissionId, nomFournisseur }]
    @track documents        = [];  // Uniquement les documents du bon Record Type

    // Notes en cours de saisie : { cellKey: valeur }
    @track notesMap         = {};

    // Modal grille de notation
    @track isGrilleModalOpen    = false;
    @track selectedSupplierId   = null;
    @track selectedSupplierName = '';

    // Modal règles
    @track isReglesModalOpen     = false;
    @track selectedDocNom        = '';
    @track selectedDocRegles     = '';
    @track selectedDocMax        = '';
    @track selectedDocElim       = '';

    // Toast
    @track toastVisible = false;
    @track toastMessage = '';
    @track toastClass   = '';
    @track toastIcon    = '';
    _toastTimer = null;

    // ─── Wire ────────────────────────────────────────────────────────────────
    @wire(getGrilleData, { commissionId: '$recordId' })
    wiredGrille({ data, error }) {
        this.isLoading = true;
        if (data) {
            this.commissionNom  = data.commissionNom  || '';
            this.appelOffresNom = data.appelOffresNom || '';
            this.recordTypeName = data.recordTypeName || '';
            this.fournisseurs   = data.fournisseurs   || [];
            
            // Filtrer les documents IMMÉDIATEMENT selon le Record Type
            this._filterDocumentsByRecordType(data.documents || []);

            // Initialiser la notesMap depuis les notes existantes
            this.notesMap = {};
            this.documents.forEach(doc => {
                doc.notes.forEach(n => {
                    if (n.noteSaisie !== null && n.noteSaisie !== undefined) {
                        this.notesMap[n.cellKey] = n.noteSaisie;
                    }
                });
            });

            // Calculer la progression pour chaque fournisseur
            this._updateSupplierProgress();

            this.hasError  = false;
            this.isLoading = false;
        } else if (error) {
            this.errorMessage = this._extractError(error);
            this.hasError     = true;
            this.isLoading    = false;
        }
    }

    _filterDocumentsByRecordType(allDocs) {
        // Mapper le Record Type aux dossiers autorisés (valeurs du champ folder dans Files_to_Display__c)
        let allowedFolders = [];

        if (this.recordTypeName === 'Depouillement_technique') {
            allowedFolders = ['dossier technique'];
        } else if (this.recordTypeName === 'Depouillement_financier') {
            allowedFolders = ['dossier financier'];
        } else if (this.recordTypeName === 'Depouillement_administratif') {
            allowedFolders = ['dossier administratif'];
        }

        // Filtrer les documents par dossier (comparaison insensible à la casse)
        if (allowedFolders.length > 0) {
            this.documents = allDocs.filter(doc =>
                allowedFolders.includes((doc.dossier || '').toLowerCase())
            );
        } else {
            this.documents = allDocs;
        }
    }

    // Vérifier si un document est autorisé pour ce Record Type
    isDocumentAllowed(docName) {
        return this.documents.some(doc => doc.nom === docName);
    }

    _updateSupplierProgress() {
        const total = this.documents.length;
        this.fournisseurs = this.fournisseurs.map(f => {
            const noted = this.documents.filter(doc => {
                const cellKey = f.soumissionId + '_' + doc.nom;
                const val = this.notesMap[cellKey];
                return val !== null && val !== undefined && val !== '';
            }).length;
            return {
                ...f,
                progress: noted + '/' + total
            };
        });
    }

    // ─── Computed : lignes de la grille ──────────────────────────────────────
    // Chaque ligne = un document avec ses cellules par fournisseur
    get lignes() {
        return this.documents.map(doc => {
            const noteMaximale     = parseFloat(doc.noteMaximale || 10);
            const noteEliminatoire = doc.noteEliminatoire != null ? parseFloat(doc.noteEliminatoire) : null;

            const cellules = this.fournisseurs.map(f => {
                const cellKey  = f.soumissionId + '_' + doc.nom;
                const valeur   = this.notesMap[cellKey];
                const hasNote  = valeur !== null && valeur !== undefined && valeur !== '';
                const noteNum  = hasNote ? parseFloat(valeur) : null;

                const isEliminatoire = hasNote && noteEliminatoire !== null && noteNum < noteEliminatoire;
                const isValid        = hasNote && !isEliminatoire && noteNum <= noteMaximale;
                const hasError       = hasNote && noteNum > noteMaximale;

                return {
                    cellKey,
                    soumissionId  : f.soumissionId,
                    valeur        : hasNote ? valeur : '',
                    inputClass    : 'input-note' + (isEliminatoire ? ' input-eliminatoire' : isValid ? ' input-valid' : ''),
                    isEliminatoire,
                    isValid,
                    hasError,
                    errorMsg      : hasError ? 'Max ' + noteMaximale : ''
                };
            });

            const hasAnyEliminatoire = cellules.some(c => c.isEliminatoire);

            return {
                nom              : doc.nom,
                dossier          : doc.dossier,
                description      : doc.description,
                noteMaximale     : doc.noteMaximale,
                noteEliminatoire : doc.noteEliminatoire,
                reglesDeNotation : doc.reglesDeNotation,
                cellules,
                rowClass         : 'doc-row' + (hasAnyEliminatoire ? ' row-eliminatoire' : ''),
                hasRegles        : !!doc.reglesDeNotation
            };
        });
    }

    // ─── Computed : colonnes fournisseurs pour le header ─────────────────────
    get colonnesFournisseurs() {
        return this.fournisseurs;
    }

    // ─── Computed : résumé par fournisseur ───────────────────────────────────
    get resumeFournisseurs() {
        return this.fournisseurs.map(f => {
            let totalNote    = 0;
            let nbNotes      = 0;
            let hasElim      = false;
            const lignesResume = this.documents.map(doc => {
                const cellKey          = f.soumissionId + '_' + doc.nom;
                const valeur           = this.notesMap[cellKey];
                const hasNote          = valeur !== null && valeur !== undefined && valeur !== '';
                const noteNum          = hasNote ? parseFloat(valeur) : null;
                const noteEliminatoire = doc.noteEliminatoire != null ? parseFloat(doc.noteEliminatoire) : null;
                const isEliminatoire   = hasNote && noteEliminatoire !== null && noteNum < noteEliminatoire;

                if (hasNote) { totalNote += noteNum; nbNotes++; }
                if (isEliminatoire) hasElim = true;

                return {
                    nomDoc       : doc.nom,
                    noteAffichee : hasNote ? noteNum + '/' + doc.noteMaximale : '—',
                    isEliminatoire,
                    statut       : isEliminatoire ? 'statut-badge statut-eliminatoire'
                                 : hasNote        ? 'statut-badge statut-valid'
                                 : 'statut-badge statut-empty'
                };
            });

            const moyenne = nbNotes > 0 ? (totalNote / nbNotes).toFixed(2) : '—';
            const moyenneNum = nbNotes > 0 ? totalNote / nbNotes : null;
            return {
                soumissionId  : f.soumissionId,
                nomFournisseur: f.nomFournisseur,
                lignes        : lignesResume,
                moyenne,
                moyenneNum,
                hasElim,
                scoreClass    : hasElim                  ? 'score-badge score-eliminatoire'
                              : moyenneNum >= 14          ? 'score-badge score-excellent'
                              : moyenneNum >= 10          ? 'score-badge score-bon'
                              : moyenneNum !== null       ? 'score-badge score-insuffisant'
                              : 'score-badge score-insuffisant',
                verdict       : hasElim ? 'statut-badge statut-eliminatoire' : 'statut-badge statut-valid',
                verdictLabel  : hasElim ? 'Éliminé' : 'Admissible'
            };
        })
        // Sort: highest score first; eliminated last; unscored last
        .sort((a, b) => {
            if (a.moyenneNum === null && b.moyenneNum === null) return 0;
            if (a.moyenneNum === null) return 1;
            if (b.moyenneNum === null) return -1;
            if (a.hasElim && !b.hasElim) return 1;
            if (!a.hasElim && b.hasElim) return -1;
            return b.moyenneNum - a.moyenneNum;
        })
        .map((item, index) => ({ ...item, rang: index + 1 }));
    }

    get hasEliminatoire() {
        return this.lignes.some(l => l.cellules.some(c => c.isEliminatoire));
    }

    get nbCellulesNotees() {
        const total    = this.documents.length * this.fournisseurs.length;
        const notees   = Object.keys(this.notesMap).filter(k => {
            const v = this.notesMap[k];
            return v !== null && v !== undefined && v !== '';
        }).length;
        return notees + ' / ' + total;
    }

    get progressStyle() {
        const total  = this.documents.length * this.fournisseurs.length;
        const notees = Object.keys(this.notesMap).filter(k => {
            const v = this.notesMap[k];
            return v !== null && v !== undefined && v !== '';
        }).length;
        const pct = total > 0 ? Math.round((notees / total) * 100) : 0;
        return 'width: ' + pct + '%';
    }

    get isSaisieView() { return this.currentView === VIEW_SAISIE; }
    get isCardsView()  { return this.currentView === VIEW_CARDS; }
    get isResumeView()  { return this.currentView === VIEW_RESUME; }

    get tabSaisieClass() {
        return 'tab-btn' + (this.currentView === VIEW_SAISIE ? ' tab-active' : '');
    }
    get tabCardsClass() {
        return 'tab-btn' + (this.currentView === VIEW_CARDS ? ' tab-active' : '');
    }
    get tabResumeClass() {
        return 'tab-btn' + (this.currentView === VIEW_RESUME ? ' tab-active' : '');
    }

    get modalProgressText() {
        if (!this.selectedSupplierId || this.documents.length === 0) return '';
        const total = this.documents.length;
        const noted = this.documents.filter(doc => {
            const cellKey = this.selectedSupplierId + '_' + doc.nom;
            const val = this.notesMap[cellKey];
            return val !== null && val !== undefined && val !== '';
        }).length;
        return 'Documents notés: ' + noted + ' / ' + total;
    }

    // Getter pour documents du fournisseur actuel avec cellules mises à jour dynamiquement
    get currentSupplierDocuments() {
        if (!this.selectedSupplierId || !this.documents) {
            return [];
        }
        
        const supplierId = this.selectedSupplierId;
        return this.documents.map(doc => {
            const noteMaximale = parseFloat(doc.noteMaximale || 10);
            const noteEliminatoire = doc.noteEliminatoire != null ? parseFloat(doc.noteEliminatoire) : null;
            
            const cellKey = supplierId + '_' + doc.nom;
            const valeur = this.notesMap[cellKey];
            const hasNote = valeur !== null && valeur !== undefined && valeur !== '';
            const noteNum = hasNote ? parseFloat(valeur) : null;
            
            const isEliminatoire = hasNote && noteEliminatoire !== null && noteNum < noteEliminatoire;
            const isValid = hasNote && !isEliminatoire && noteNum <= noteMaximale;
            const hasError = hasNote && noteNum > noteMaximale;
            
            return {
                nom: doc.nom,
                noteMaximale,
                noteEliminatoire,
                rowClass: isEliminatoire ? 'row-eliminatoire' : '',
                cellule: {
                    cellKey,
                    valeur: hasNote ? valeur : '',
                    inputClass: 'input-note' + (isEliminatoire ? ' input-eliminatoire' : isValid ? ' input-valid' : ''),
                    isEliminatoire,
                    isValid,
                    hasError,
                    errorMsg: hasError ? 'Max ' + noteMaximale : ''
                }
            };
        });
    }

    get isSubmitDisabled() {
        return this.isLoading;
    }

    // ─── Saisie ───────────────────────────────────────────────────────────────
    handleNoteChange(event) {
        const cellKey = event.target.dataset.cellkey;
        // Extraire le nom du document du cellKey (format: soumissionId_nomDoc)
        const parts = cellKey.split('_');
        const docName = parts.slice(1).join('_'); // Rejoindre au cas où le nom contient des _
        
        // Vérifier que le document est autorisé
        if (!this.isDocumentAllowed(docName)) {
            this._showToast('Erreur', 'Ce document n\'est pas autorisé pour ce type de comité', 'error');
            event.target.value = ''; // Vider le champ
            return;
        }
        
        const value   = event.target.value !== '' ? parseFloat(event.target.value) : null;
        // Copie pour forcer la réactivité LWC
        const newMap  = Object.assign({}, this.notesMap);
        newMap[cellKey] = value;
        this.notesMap = newMap;
        // Mettre à jour la progression
        this._updateSupplierProgress();
    }

    // ─── Sauvegarde ──────────────────────────────────────────────────────────
    async saveDraft() {
        await this._doSave('Brouillon sauvegardé avec succès');
    }

    async submitNotes() {
        await this._doSave('Notation soumise avec succès !');
    }

    async _doSave(successMsg) {
        if (this.isLoading) return;
        this.isLoading = true;
        try {
            // Reconstruire le JSON : { soumissionId: { nomDoc: note } }
            const outer = {};
            this.fournisseurs.forEach(f => {
                const inner = {};
                // Utiliser ONLY this.documents (filtrés) pour la sauvegarde
                this.documents.forEach(doc => {
                    const cellKey = f.soumissionId + '_' + doc.nom;
                    const val     = this.notesMap[cellKey];
                    // Double vérification: le document doit être autorisé
                    if (this.isDocumentAllowed(doc.nom) && val !== null && val !== undefined && val !== '') {
                        inner[doc.nom] = val;
                    }
                });
                if (Object.keys(inner).length > 0) {
                    outer[f.soumissionId] = inner;
                }
            });

            await saveNotes({ commissionId: this.recordId, notesJson: JSON.stringify(outer) });
            this._showToast('Succès', successMsg, 'success');
        } catch (error) {
            this._showToast('Erreur', this._extractError(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // ─── Navigation ──────────────────────────────────────────────────────────
    switchToCards()  { this.currentView = VIEW_CARDS; }
    switchToResume() { this.currentView = VIEW_RESUME; }

    // ─── Modal Grille ─────────────────────────────────────────────────────────
    openGrilleForSupplier(event) {
        const supplierId = event.currentTarget.dataset.supplierId;
        const supplier = this.fournisseurs.find(f => f.soumissionId === supplierId);
        
        if (supplier) {
            this.selectedSupplierId = supplierId;
            this.selectedSupplierName = supplier.nomFournisseur;
            this.isGrilleModalOpen = true;
        }
    }

    closeGrilleModal() {
        this.isGrilleModalOpen = false;
        this.selectedSupplierId = null;
        this.selectedSupplierName = '';
    }

    saveModalNotes() {
        this._doSave('Notes enregistrées avec succès');
    }

    // ─── Modal règles ─────────────────────────────────────────────────────────
    openRegles(event) {
        const nom  = event.currentTarget.dataset.nom;
        const doc  = this.documents.find(d => d.nom === nom);
        if (doc) {
            this.selectedDocNom    = doc.nom;
            this.selectedDocRegles = doc.reglesDeNotation;
            this.selectedDocMax    = doc.noteMaximale;
            this.selectedDocElim   = doc.noteEliminatoire;
            this.isReglesModalOpen = true;
        }
    }

    closeReglesModal()     { this.isReglesModalOpen = false; }
    stopPropagation(event) { event.stopPropagation(); }

    // ─── Toast ───────────────────────────────────────────────────────────────
    _showToast(title, message, variant) {
        try {
            this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
        } catch (e) {
            this.toastMessage = title + ' : ' + message;
            this.toastIcon    = variant === 'success' ? 'utility:check'
                              : variant === 'error'   ? 'utility:error'
                              : 'utility:warning';
            this.toastClass   = 'custom-toast toast-' + variant;
            this.toastVisible = true;
            if (this._toastTimer) clearTimeout(this._toastTimer);
            this._toastTimer  = setTimeout(() => { this.toastVisible = false; }, 4000);
        }
    }

    _extractError(error) {
        if (typeof error === 'string') return error;
        if (error && error.body && error.body.message) return error.body.message;
        if (error && error.message) return error.message;
        return 'Une erreur inattendue est survenue.';
    }
}