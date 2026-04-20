import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveComparativeFile from '@salesforce/apex/ComparatifDesprixService.saveComparativeFile';

export default class AgentTableauComparatif extends LightningElement {
   /* @api displayData; // Donnée envoyée par l'Agent (le texte du prompt)
    @api recordId;    // ID de l'Appel d'Offre

    handleSave() {
        if (!this.displayData || !this.recordId) {
            console.error('Données manquantes : recordId ou displayData');
            return;
        }
        saveFile({ rfpId: this.recordId, content: this.displayData })
            .then(() => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Succès',
                    message: 'Fichier enregistré avec succès !',
                    variant: 'success'
                }));
            })
            .catch(error => { console.error(error); });
    }*/

    @api value;
    @api fournisseurs = [];
    @api recommandationIA;
    @api aiResponse;

    isModalOpen = false;
    shouldResetModalScroll = false;
    currentPage = 1;
    pageSize = 25;

    pageSizeOptionValues = [25, 50, 100];

    get normalizedFournisseurs() {
        if (Array.isArray(this.value)) {
            return this.value;
        }

        if (this.value && Array.isArray(this.value.fournisseurs)) {
            return this.value.fournisseurs;
        }

        if (Array.isArray(this.fournisseurs)) {
            return this.fournisseurs;
        }

        const fournisseursJson = typeof this.value === 'string' && this.value.trim()
            ? this.value
            : this.fournisseurs;

        if (typeof fournisseursJson === 'string' && fournisseursJson.trim()) {
            try {
                const parsed = JSON.parse(fournisseursJson);
                return Array.isArray(parsed) ? parsed : [];
            } catch (e) {
                return [];
            }
        }

        return [];
    }

    get processedFournisseurs() {
        const fournisseurs = this.normalizedFournisseurs;
        if (!fournisseurs.length) return [];
        
        // Trouver le prix minimum pour mettre en avant le meilleur
        const prices = fournisseurs
            .map(f => Number(f.totalTTC))
            .filter(p => Number.isFinite(p) && p > 0);
        const minPrice = prices.length ? Math.min(...prices) : null;

        return fournisseurs.map(f => ({
            ...f,
            supplierLabel: f.displayName || f.nom || 'Fournisseur',
            isWinner: Number(f.totalTTC) === minPrice,
            badgeClass: Number(f.totalTTC) === minPrice ? 'badge-green' : 'badge-gray',
            rowClass: Number(f.totalTTC) === minPrice ? 'winner-row' : 'comparison-row',
            verdictLabel: Number(f.totalTTC) === minPrice ? 'Meilleur prix' : 'Alternative',
            gapAmount: Number.isFinite(minPrice) ? Math.max(Number(f.totalTTC) - minPrice, 0) : null,
            gapPercent: Number.isFinite(minPrice) && minPrice > 0
                ? Math.max(((Number(f.totalTTC) - minPrice) / minPrice) * 100, 0)
                : null,
            gapPercentLabel: Number.isFinite(minPrice) && minPrice > 0
                ? this.formatPercent(Math.max(((Number(f.totalTTC) - minPrice) / minPrice) * 100, 0))
                : 'N/A',
            priceBadgeClass: Number(f.totalTTC) === minPrice ? 'price-pill-winner' : 'price-pill-neutral'
        })).map(f => {
            const meta = this.parseDetails(f.details);
            const aggregates = meta.aggregates || {};
            const priceScore = this.computePriceScore(Number(f.totalTTC), minPrice);
            const delayScore = this.computeDelayScore(Number(aggregates.avgDelaiLivraison));
            const qualityScore = this.computeQualityScore(Number(meta.completenessPercent), Number(aggregates.conformityPercent));
            const finalScore = this.roundScore((priceScore * 0.5) + (delayScore * 0.2) + (qualityScore * 0.3));

            return {
                ...f,
                decisionScore: finalScore,
                avgDelai: Number.isFinite(Number(aggregates.avgDelaiLivraison))
                    ? Number(aggregates.avgDelaiLivraison)
                    : null,
                conformityPercent: Number.isFinite(Number(aggregates.conformityPercent))
                    ? Number(aggregates.conformityPercent)
                    : 0,
                riskFlags: Array.isArray(meta.riskFlags) ? meta.riskFlags : [],
                meta
            };
        });
    }

    get supplierColumns() {
        return this.tableFournisseurs.map((f, index) => ({
            key: `${f.supplierLabel}-${index}`,
            name: f.supplierLabel
        }));
    }

    get detectedHeaders() {
        const headers = new Set();

        this.tableFournisseurs.forEach(supplier => {
            (supplier.meta?.headers || []).forEach(header => {
                if (String(header).trim()) {
                    headers.add(String(header).trim());
                }
            });
        });

        return Array.from(headers);
    }

    get dynamicLineHeaders() {
        const headers = new Set();

        this.tableFournisseurs.forEach(supplier => {
            (supplier.meta?.lineItemsPreview || []).forEach(item => {
                const rawValues = item?.rawValues && typeof item.rawValues === 'object' ? item.rawValues : {};
                Object.keys(rawValues).forEach(header => {
                    if (String(header).trim()) {
                        headers.add(String(header).trim());
                    }
                });
            });
        });

        return Array.from(headers);
    }

    get dynamicStructureRows() {
        const headers = this.detectedHeaders;

        return this.tableFournisseurs.map((supplier, index) => {
            const sampleValues = supplier.meta?.sampleValues || {};

            return {
                key: `${supplier.supplierLabel}-dynamic-${index}`,
                fournisseur: supplier.supplierLabel,
                rowClass: this.supplierRankClassByName[supplier.supplierLabel] || 'rank-row-default',
                cells: headers.map(header => ({
                    key: `${supplier.supplierLabel}-${header}`,
                    value: String(sampleValues[header] ?? '—')
                }))
            };
        });
    }

    get dynamicLinePreviewRows() {
        const headers = this.dynamicLineHeaders;

        return this.tableFournisseurs.map((supplier, index) => {
            const firstItem = supplier.meta?.lineItemsPreview?.[0] || {};
            const rawValues = firstItem.rawValues && typeof firstItem.rawValues === 'object' ? firstItem.rawValues : {};

            return {
                key: `${supplier.supplierLabel}-line-preview-${index}`,
                fournisseur: supplier.supplierLabel,
                rowClass: this.supplierRankClassByName[supplier.supplierLabel] || 'rank-row-default',
                cells: headers.map(header => ({
                    key: `${supplier.supplierLabel}-${header}`,
                    value: String(rawValues[header] ?? firstItem[header] ?? '—')
                }))
            };
        });
    }

    get generalInfo() {
        const first = this.tableFournisseurs[0];
        const firstItem = first?.meta?.lineItemsPreview?.[0] || {};
        const currency = first?.meta?.aggregates?.currencies?.[0] || 'MAD';
        return {
            aoRef: firstItem.referenceAo || 'N/A',
            project: 'Analyse des offres financières',
            openingDate: new Date().toLocaleDateString('fr-MA'),
            currency
        };
    }

    get lineComparisonRows() {
        const supplierNames = this.supplierColumns.map(s => s.name);
        const rowsByKey = new Map();

        this.tableFournisseurs.forEach((supplier, supplierIndex) => {
            const items = supplier.meta?.lineItemsPreview || [];
            items.forEach((item, idx) => {
                const refArticle = item.referenceArticle || item.reference || `Ligne ${idx + 1}`;
                const description = item.description || 'N/A';
                const key = `${refArticle}|${description}`;

                if (!rowsByKey.has(key)) {
                    rowsByKey.set(key, {
                        key,
                        referenceArticle: refArticle,
                        description,
                        quantite: item.quantite ?? 'N/A',
                        offers: {}
                    });
                }

                const row = rowsByKey.get(key);
                row.offers[supplier.supplierLabel] = {
                    pu: this.formatMad(item.prixUnitaire),
                    total: this.formatMad(item.totalTTC ?? item.totalHT)
                };

                if (row.quantite === 'N/A' && item.quantite != null) {
                    row.quantite = item.quantite;
                }
            });
        });

        return Array.from(rowsByKey.values()).map(row => ({
            ...row,
            supplierOffers: supplierNames.map(name => ({
                key: `${row.key}-${name}`,
                ...((row.offers && row.offers[name]) || { pu: '-', total: '-' })
            }))
        }));
    }

    get financialSummaryRows() {
        return this.buildFinancialSummaryRows(this.paginatedFournisseurs, this.pageStartIndex);
    }

    get qualitativeRows() {
        return this.buildQualitativeRows(this.paginatedFournisseurs, this.pageStartIndex);
    }

    get scoreRows() {
        return this.buildScoreRows(this.paginatedFournisseurs, this.pageStartIndex);
    }

    get allFinancialSummaryRows() {
        return this.buildFinancialSummaryRows(this.tableFournisseurs, 0);
    }

    get allQualitativeRows() {
        return this.buildQualitativeRows(this.tableFournisseurs, 0);
    }

    get allScoreRows() {
        return this.buildScoreRows(this.tableFournisseurs, 0);
    }

    get totalSuppliers() {
        return this.tableFournisseurs.length;
    }

    get totalPages() {
        return Math.max(1, Math.ceil(this.totalSuppliers / this.pageSize));
    }

    get normalizedCurrentPage() {
        return Math.min(Math.max(this.currentPage, 1), this.totalPages);
    }

    get pageStartIndex() {
        return (this.normalizedCurrentPage - 1) * this.pageSize;
    }

    get paginatedFournisseurs() {
        return this.tableFournisseurs.slice(this.pageStartIndex, this.pageStartIndex + this.pageSize);
    }

    get showPagination() {
        return this.totalSuppliers > 0;
    }

    get isPreviousDisabled() {
        return this.normalizedCurrentPage <= 1;
    }

    get isNextDisabled() {
        return this.normalizedCurrentPage >= this.totalPages;
    }

    get paginationLabel() {
        if (!this.totalSuppliers) {
            return '0 fournisseur';
        }

        const start = this.pageStartIndex + 1;
        const end = Math.min(this.pageStartIndex + this.pageSize, this.totalSuppliers);
        return `${start}-${end} / ${this.totalSuppliers} fournisseurs`;
    }

    get pageIndicatorLabel() {
        return `Page ${this.normalizedCurrentPage} / ${this.totalPages}`;
    }

    get pageSizeOptions() {
        return this.pageSizeOptionValues.map(value => ({
            key: `size-${value}`,
            value: String(value),
            label: `${value}`,
            selected: value === this.pageSize
        }));
    }

    get tableFournisseurs() {
        return [...this.processedFournisseurs].sort((left, right) => {
            const leftAmount = Number(left.totalTTC);
            const rightAmount = Number(right.totalTTC);

            if (!Number.isFinite(leftAmount) && !Number.isFinite(rightAmount)) {
                return 0;
            }

            if (!Number.isFinite(leftAmount)) {
                return 1;
            }

            if (!Number.isFinite(rightAmount)) {
                return -1;
            }

            return leftAmount - rightAmount;
        });
    }

    get topWinner() {
        return this.tableFournisseurs.length ? this.tableFournisseurs[0] : null;
    }

    get hasFournisseurs() {
        return this.tableFournisseurs.length > 0;
    }

    get recommendationText() {
        if (!this.topWinner) {
            return 'Aucun fournisseur valide trouvé pour établir une recommandation.';
        }

        const amount = this.formatMad(this.topWinner.totalTTC);
        const winnerMeta = this.parseDetails(this.topWinner.details);
        const completeness = this.formatPercent(winnerMeta.completenessPercent ?? 0);
        const delai = this.topWinner.avgDelai !== null ? `${this.topWinner.avgDelai.toFixed(1)} j` : 'N/A';
        const score = `${this.topWinner.decisionScore}/100`;
        return `🏆 Fournisseur Idéal: ${this.topWinner.displayName || this.topWinner.nom}, car il combine le meilleur TTC (${amount}), le meilleur score (${score}), un délai moyen de ${delai} et une complétude de ${completeness}.`;
    }

    get supplierRankClassByName() {
        const rankMap = {};
        this.tableFournisseurs.forEach((supplier, idx) => {
            if (idx === 0) {
                rankMap[supplier.supplierLabel] = 'rank-row-winner';
            } else if (idx === 1) {
                rankMap[supplier.supplierLabel] = 'rank-row-medium';
            } else {
                rankMap[supplier.supplierLabel] = 'rank-row-default';
            }
        });
        return rankMap;
    }

    get recommendationLines() {
        if (!this.topWinner) {
            return [];
        }

        const winnerMeta = this.parseDetails(this.topWinner.details);
        const competitors = this.tableFournisseurs.filter(f => !f.isWinner);

        return competitors.map(competitor => {
            const competitorMeta = this.parseDetails(competitor.details);
            const missingHeaders = this.diffHeaders(winnerMeta.headers, competitorMeta.headers);
            const extraHeaders = this.diffHeaders(competitorMeta.headers, winnerMeta.headers);
            const amountDiff = this.formatMad(competitor.gapAmount);
            const winnerCompleteness = Number(winnerMeta.completenessPercent || 0);
            const competitorCompleteness = Number(competitorMeta.completenessPercent || 0);
            const completenessDelta = this.formatPercent(Math.max(winnerCompleteness - competitorCompleteness, 0));
            const valueDiffs = this.valueDifferences(winnerMeta.sampleValues, competitorMeta.sampleValues);
            const delayText = competitor.avgDelai !== null ? `${competitor.avgDelai.toFixed(1)} j` : 'N/A';
            const riskText = competitor.riskFlags.length ? competitor.riskFlags.slice(0, 2).join(', ') : 'Risque faible';

            let csvDelta = 'champs CSV comparables';
            if (missingHeaders.length || extraHeaders.length) {
                const missingText = missingHeaders.length
                    ? `manque: ${missingHeaders.slice(0, 3).join(', ')}`
                    : null;
                const extraText = extraHeaders.length
                    ? `en plus: ${extraHeaders.slice(0, 3).join(', ')}`
                    : null;
                csvDelta = [missingText, extraText].filter(Boolean).join(' | ');
            }

            const valuesPreview = valueDiffs.length
                ? `valeurs différentes: ${valueDiffs.slice(0, 2).join(' ; ')}`
                : 'valeurs clés proches du winner';

            return `• vs ${competitor.supplierLabel}: +${amountDiff} (${competitor.gapPercentLabel}), score ${competitor.decisionScore}/100, délai ${delayText}, complétude -${completenessDelta}, ${csvDelta}, ${valuesPreview}, risques: ${riskText}.`;
        });
    }

    formatMad(value) {
        const amount = Number(value);

        if (!Number.isFinite(amount)) {
            return 'N/A';
        }

        return new Intl.NumberFormat('fr-MA', {
            style: 'currency',
            currency: 'MAD',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(amount);
    }

    formatPercent(value) {
        const amount = Number(value);

        if (!Number.isFinite(amount)) {
            return 'N/A';
        }

        return `${amount.toFixed(1)} %`;
    }

    parseDetails(rawDetails) {
        if (!rawDetails || typeof rawDetails !== 'string') {
            return {
                headers: [],
                sampleValues: {},
                nonEmptyCounts: {},
                numericTotals: {},
                completenessPercent: 0
            };
        }

        try {
            const parsed = JSON.parse(rawDetails);
            return {
                headers: Array.isArray(parsed.headers)
                    ? parsed.headers.map(h => String(h).trim()).filter(Boolean)
                    : []
                ,
                sampleValues: parsed.sampleValues && typeof parsed.sampleValues === 'object'
                    ? parsed.sampleValues
                    : {},
                nonEmptyCounts: parsed.nonEmptyCounts && typeof parsed.nonEmptyCounts === 'object'
                    ? parsed.nonEmptyCounts
                    : {},
                numericTotals: parsed.numericTotals && typeof parsed.numericTotals === 'object'
                    ? parsed.numericTotals
                    : {},
                aggregates: parsed.aggregates && typeof parsed.aggregates === 'object'
                    ? parsed.aggregates
                    : {},
                riskFlags: Array.isArray(parsed.riskFlags)
                    ? parsed.riskFlags
                    : [],
                lineItemsPreview: Array.isArray(parsed.lineItemsPreview)
                    ? parsed.lineItemsPreview
                    : [],
                completenessPercent: Number.isFinite(Number(parsed.completenessPercent))
                    ? Number(parsed.completenessPercent)
                    : 0
            };
        } catch (e) {
            return {
                headers: [],
                sampleValues: {},
                nonEmptyCounts: {},
                numericTotals: {},
                aggregates: {},
                riskFlags: [],
                lineItemsPreview: [],
                completenessPercent: 0
            };
        }
    }

    diffHeaders(baseHeaders, comparedHeaders) {
        const comparedSet = new Set(comparedHeaders.map(h => h.toLowerCase()));
        return baseHeaders.filter(h => !comparedSet.has(h.toLowerCase()));
    }

    valueDifferences(baseValues, comparedValues) {
        const diffs = [];
        Object.keys(baseValues || {}).forEach(header => {
            const left = String(baseValues[header] ?? '').trim();
            const right = String((comparedValues || {})[header] ?? '').trim();

            if (left && right && left !== right) {
                diffs.push(`${header}: "${left}" vs "${right}"`);
            }
        });

        return diffs;
    }

    computePriceScore(amount, minAmount) {
        if (!Number.isFinite(amount) || !Number.isFinite(minAmount) || minAmount <= 0) {
            return 0;
        }

        return this.roundScore(Math.max(0, 100 - (((amount - minAmount) / minAmount) * 100)));
    }

    computeDelayScore(avgDelai) {
        if (!Number.isFinite(avgDelai) || avgDelai <= 0) {
            return 50;
        }

        if (avgDelai <= 7) return 100;
        if (avgDelai <= 14) return 85;
        if (avgDelai <= 21) return 70;
        if (avgDelai <= 30) return 55;
        return 35;
    }

    computeQualityScore(completeness, conformity) {
        const normalizedCompleteness = Number.isFinite(completeness) ? completeness : 0;
        const normalizedConformity = Number.isFinite(conformity) ? conformity : 0;
        return this.roundScore((normalizedCompleteness * 0.5) + (normalizedConformity * 0.5));
    }

    roundScore(value) {
        const num = Number(value);
        if (!Number.isFinite(num)) {
            return 0;
        }

        return Math.max(0, Math.min(100, Number(num.toFixed(1))));
    }

    buildFinancialSummaryRows(suppliers, startIndex = 0) {
        return suppliers.map((supplier, idx) => {
            const aggregates = supplier.meta?.aggregates || {};
            const absoluteRank = startIndex + idx + 1;

            return {
                key: `${supplier.supplierLabel}-summary-${absoluteRank}`,
                fournisseur: supplier.supplierLabel,
                totalHT: this.formatMad(aggregates.totalHT),
                totalTVA: this.formatMad(aggregates.totalTVA),
                totalTTC: this.formatMad(supplier.totalTTC),
                rank: absoluteRank,
                rankLabel: absoluteRank === 1 ? '🥇 1' : String(absoluteRank),
                rowClass: this.supplierRankClassByName[supplier.supplierLabel] || 'rank-row-default'
            };
        });
    }

    buildQualitativeRows(suppliers, startIndex = 0) {
        return suppliers.map((supplier, idx) => {
            const aggregates = supplier.meta?.aggregates || {};
            const absoluteRank = startIndex + idx;
            const payment = aggregates.paymentTerms?.[0] || 'N/A';
            const validity = aggregates.validityTerms?.[0] || 'N/A';
            const delay = supplier.avgDelai !== null ? `${supplier.avgDelai.toFixed(1)} jours` : 'N/A';
            const conformity = supplier.conformityPercent >= 80 ? '✔️' : '⚠️';
            const commentary = absoluteRank === 0
                ? '⭐ Meilleure offre globale'
                : (supplier.riskFlags?.[0] || 'Bon compromis');

            return {
                key: `${supplier.supplierLabel}-qualitative-${absoluteRank}`,
                fournisseur: supplier.supplierLabel,
                delai: delay,
                paiement: payment,
                conformite: conformity,
                validite: validity,
                commentaire: commentary,
                rowClass: this.supplierRankClassByName[supplier.supplierLabel] || 'rank-row-default'
            };
        });
    }

    buildScoreRows(suppliers, startIndex = 0) {
        return suppliers.map((supplier, idx) => {
            const absoluteRank = startIndex + idx + 1;
            const price = this.roundScore(supplier.decisionScore * 0.5);
            const delay = this.roundScore(this.computeDelayScore(supplier.avgDelai) * 0.2);
            const quality = this.roundScore(this.computeQualityScore(Number(supplier.meta?.completenessPercent || 0), supplier.conformityPercent) * 0.3);
            return {
                key: `${supplier.supplierLabel}-score-${absoluteRank}`,
                fournisseur: supplier.supplierLabel,
                prix: price,
                delai: delay,
                qualite: quality,
                total: supplier.decisionScore,
                totalLabel: absoluteRank === 1 ? `${supplier.decisionScore} 🥇` : `${supplier.decisionScore}`,
                rowClass: this.supplierRankClassByName[supplier.supplierLabel] || 'rank-row-default'
            };
        });
    }

    generateCSV() {
        const rows = [];
        
        // Header info
        rows.push('COMPARATIF DES OFFRES FINANCIÈRES');
        rows.push('');
        rows.push(this.escapeCSVRow(['Réf AO', this.generalInfo.aoRef]));
        rows.push(this.escapeCSVRow(['Projet', this.generalInfo.project]));
        rows.push(this.escapeCSVRow(['Date ouverture', this.generalInfo.openingDate]));
        rows.push(this.escapeCSVRow(['Devise', this.generalInfo.currency]));
        rows.push('');

        // Section 1: Synthèse financière
        rows.push('SYNTHÈSE FINANCIÈRE');
        const financialHeader = ['Fournisseur', 'Total HT', 'TVA', 'Total TTC', 'Classement'];
        rows.push(this.escapeCSVRow(financialHeader));
        this.allFinancialSummaryRows.forEach(row => {
            rows.push(this.escapeCSVRow([
                row.fournisseur,
                row.totalHT,
                row.totalTVA,
                row.totalTTC,
                row.rank
            ]));
        });
        rows.push('');

        // Section 2: Analyse qualitative
        rows.push('ANALYSE QUALITATIVE');
        const qualitHeader = ['Fournisseur', 'Délai livraison', 'Paiement', 'Conformité', 'Validité', 'Commentaire'];
        rows.push(this.escapeCSVRow(qualitHeader));
        this.allQualitativeRows.forEach(row => {
            rows.push(this.escapeCSVRow([
                row.fournisseur,
                row.delai,
                row.paiement,
                row.conformite,
                row.validite,
                row.commentaire
            ]));
        });
        rows.push('');

        // Section 3: Score global
        rows.push('SCORE GLOBAL');
        const scoreHeader = ['Fournisseur', 'Prix (50%)', 'Délai (20%)', 'Qualité (30%)', 'Score final'];
        rows.push(this.escapeCSVRow(scoreHeader));
        this.allScoreRows.forEach(row => {
            rows.push(this.escapeCSVRow([
                row.fournisseur,
                row.prix,
                row.delai,
                row.qualite,
                row.total
            ]));
        });
        rows.push('');

        // Recommandation
        rows.push('RECOMMANDATION');
        rows.push(this.escapeCSVRow([this.recommendationText]));
        if (this.recommendationLines && this.recommendationLines.length > 0) {
            rows.push('');
            rows.push('ANALYSES COMPARATIVES');
            this.recommendationLines.forEach(line => {
                rows.push(this.escapeCSVRow([line]));
            });
        }

        return rows.join('\n');
    }

    escapeCSVRow(values) {
        return values.map(value => {
            const text = String(value ?? '');
            if (text.includes(';') || text.includes('"') || text.includes('\n') || text.includes('\r')) {
                return `"${text.replace(/"/g, '""')}"`;
            }
            return text;
        }).join(';');
    }

    escapeCSVLine(line) {
        if (line.includes(';') || line.includes('"') || line.includes('\n')) {
            return `"${line.replace(/"/g, '""')}"`;
        }
        return line;
    }

    openModal() {
        this.isModalOpen = true;
        this.shouldResetModalScroll = true;
        this.currentPage = 1;
    }

    closeModal() {
        this.isModalOpen = false;
    }

    renderedCallback() {
        if (!this.isModalOpen || !this.shouldResetModalScroll) {
            return;
        }

        // Defer one frame so modal is rendered before resetting its scroll.
        requestAnimationFrame(() => {
            const modalContent = this.template.querySelector('.modal-content');
            if (modalContent) {
                modalContent.scrollTop = 0;
            }
            this.shouldResetModalScroll = false;
        });
    }

    handlePreviousPage() {
        if (this.isPreviousDisabled) {
            return;
        }

        this.currentPage = this.normalizedCurrentPage - 1;
        this.shouldResetModalScroll = true;
    }

    handleNextPage() {
        if (this.isNextDisabled) {
            return;
        }

        this.currentPage = this.normalizedCurrentPage + 1;
        this.shouldResetModalScroll = true;
    }

    handlePageSizeChange(event) {
        const nextSize = Number(event.target.value);
        if (!Number.isFinite(nextSize) || nextSize <= 0) {
            return;
        }

        this.pageSize = nextSize;
        this.currentPage = 1;
        this.shouldResetModalScroll = true;
    }

    async handleExportCSV() {
        try {
            const csvContent = this.generateCSV();
            const timestamp = new Date().toISOString().replace(/[:.]/g, '-').split('T')[0];
            const fileName = `Comparatif_Offres_${timestamp}.csv`;

            // Call Apex to save file
            await saveComparativeFile({
                fileName: fileName,
                fileContent: csvContent
            });

            // Show success toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Succès',
                    message: `Fichier "${fileName}" a été créé avec succès dans Files!`,
                    variant: 'success',
                    mode: 'pester'
                })
            );
        } catch (error) {
            // Show error toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Erreur',
                    message: `Impossible de créer le fichier: ${error.message}`,
                    variant: 'error',
                    mode: 'sticky'
                })
            );
        }
    }
}