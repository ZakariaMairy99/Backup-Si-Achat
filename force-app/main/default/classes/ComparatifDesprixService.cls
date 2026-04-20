global without sharing class ComparatifDesprixService {

    global class ComparisonOutput {
        @InvocableVariable @AuraEnabled global List<FournisseurResult> fournisseurs;
        @InvocableVariable @AuraEnabled global String recommandationIA;
    }

    global class FournisseurResult {
        @AuraEnabled @InvocableVariable global String nom;
        @AuraEnabled @InvocableVariable global String displayName;
        @AuraEnabled @InvocableVariable global Decimal totalTTC;
        @AuraEnabled @InvocableVariable global String statut;
        @AuraEnabled @InvocableVariable global String details; // Pour afficher un résumé si besoin
    }

    @InvocableMethod(label='Extraire et Comparer les Prix Dynamiques')
    global static List<ComparisonOutput> getCsvData(List<Appel_Offres__c> inputRecords) {
        List<ComparisonOutput> finalOutputs = new List<ComparisonOutput>();
        if(inputRecords == null || inputRecords.isEmpty()) return finalOutputs;
        
        Id rfpId = inputRecords[0].Id;
        ComparisonOutput output = new ComparisonOutput();
        output.fournisseurs = new List<FournisseurResult>();

        List<Soumission__c> soumissions = [
            SELECT Id, Name, Reponse__c, Compte_Fournisseur__r.Name
            FROM Soumission__c
            WHERE Appel_Offres__c = :rfpId
        ];

        for (Soumission__c s : soumissions) {
            try {
                String responsePayload = s.Reponse__c;
                String fileId = parseFileIdFromJSON(responsePayload);
                if(String.isNotBlank(fileId)) {
                    ContentVersion cv = [SELECT VersionData FROM ContentVersion WHERE (ContentDocumentId = :fileId OR Id = :fileId) AND IsLatest = true LIMIT 1];
                    
                    // ANALYSE DU CSV DYNAMIQUE
                    String supplierName = resolveSupplierDisplayName(responsePayload, s);
                    FournisseurResult fr = analyserCSV(cv.VersionData.toString(), supplierName);
                    output.fournisseurs.add(fr);
                }
            } catch(Exception e) { System.debug('Erreur: ' + e.getMessage()); }
        }
        
        output.recommandationIA = 'Analyse terminée sur ' + output.fournisseurs.size() + ' fournisseurs.';
        finalOutputs.add(output);
        return finalOutputs;
    }

    // --- LOGIQUE D'ANALYSE DYNAMIQUE ---
    private static FournisseurResult analyserCSV(String csvContent, String supplierName) {
        FournisseurResult fr = new FournisseurResult();
        fr.nom = supplierName;
        fr.displayName = supplierName;
        fr.totalTTC = 0;
        fr.details = '{}';

        List<String> lines = splitCsvRows(csvContent);
        if(lines.size() < 2) return fr;

        // 1. Détection des colonnes
        String rawHeaderLine = lines[0];
        String headerLine = rawHeaderLine.toLowerCase();
        String delimiter = detectDelimiter(rawHeaderLine);
        List<String> headers = splitCsvColumns(headerLine, delimiter);
        List<String> rawHeaders = splitCsvColumns(rawHeaderLine, delimiter);
        List<String> normalizedHeaders = new List<String>();

        for (Integer index = 0; index < rawHeaders.size(); index++) {
            String headerValue = rawHeaders[index] == null ? '' : rawHeaders[index].trim();
            if (String.isBlank(headerValue)) {
                headerValue = 'Colonne_' + String.valueOf(index + 1);
            }
            normalizedHeaders.add(headerValue);
        }

        Map<String, Integer> nonEmptyCountsByHeader = new Map<String, Integer>();
        Map<String, Decimal> numericTotalsByHeader = new Map<String, Decimal>();
        Map<String, String> sampleValuesByHeader = new Map<String, String>();
        Integer nonEmptyCellCount = 0;
        Integer rowsWithData = 0;
        
        Integer idxReferenceAo = findColumnIndex(headers, new List<String>{ 'reference ap', 'référence ap', 'ref ao', 'appel d\'offres', 'ao' });
        Integer idxReferenceArticle = findColumnIndex(headers, new List<String>{ 'reference article', 'référence article', 'ref article', 'article', 'sku' });
        Integer idxDescription = findColumnIndex(headers, new List<String>{ 'description', 'designation', 'désignation', 'libelle', 'libellé' });
        Integer idxQuantite = findColumnIndex(headers, new List<String>{ 'quantite', 'quantité', 'qte', 'qté' });
        Integer idxPrixUnitaire = findColumnIndex(headers, new List<String>{ 'prix unitaire', 'pu', 'unit price', 'prixu' });
        Integer idxTotalHT = findColumnIndex(headers, new List<String>{ 'total ht', 'montant ht', 'ht' });
        Integer idxTVA = findColumnIndex(headers, new List<String>{ 'tva', 'taxe', 'vat' });
        Integer idxTotalTTC = findColumnIndex(headers, new List<String>{ 'total ttc', 'montant ttc', 'ttc', 'prix public' });
        Integer idxDevise = findColumnIndex(headers, new List<String>{ 'devise', 'currency', 'curr' });
        Integer idxDelai = findColumnIndex(headers, new List<String>{ 'delai', 'délai', 'livraison', 'delivery' });
        Integer idxPaiement = findColumnIndex(headers, new List<String>{ 'paiement', 'payment', 'modalite', 'modalité' });
        Integer idxValidite = findColumnIndex(headers, new List<String>{ 'validite', 'validité', 'validity' });
        Integer idxCommentaire = findColumnIndex(headers, new List<String>{ 'commentaire', 'comments', 'observation' });

        String priceColumnName = idxTotalTTC >= 0 && idxTotalTTC < rawHeaders.size() ? rawHeaders[idxTotalTTC].trim() : null;

        Decimal totalHTGlobal = 0;
        Decimal totalTTCGlobal = 0;
        Decimal totalTVAGlobal = 0;
        Decimal sumDelai = 0;
        Integer delaiCount = 0;
        Integer conformRows = 0;
        Set<String> currencies = new Set<String>();
        Set<String> paymentTerms = new Set<String>();
        Set<String> validityTerms = new Set<String>();
        List<Object> lineItemsPreview = new List<Object>();

        // 2. Lecture ligne par ligne de tout le fichier
        for (Integer j = 1; j < lines.size(); j++) {
            List<String> columns = splitCsvColumns(lines[j], delimiter);
            Boolean rowHasData = false;

            for (Integer c = 0; c < normalizedHeaders.size(); c++) {
                String headerName = normalizedHeaders[c];
                String rawValue = c < columns.size() ? columns[c] : '';
                String cleanedValue = rawValue == null ? '' : rawValue.trim();

                if (String.isNotBlank(cleanedValue)) {
                    rowHasData = true;
                    nonEmptyCellCount++;
                    Integer existingCount = nonEmptyCountsByHeader.containsKey(headerName)
                        ? nonEmptyCountsByHeader.get(headerName)
                        : 0;
                    nonEmptyCountsByHeader.put(headerName, existingCount + 1);

                    if (!sampleValuesByHeader.containsKey(headerName)) {
                        sampleValuesByHeader.put(headerName, cleanedValue);
                    }

                    Decimal numericValue = parseDecimalSafe(cleanedValue);
                    if (numericValue != null) {
                        Decimal existingTotal = numericTotalsByHeader.containsKey(headerName)
                            ? numericTotalsByHeader.get(headerName)
                            : 0;
                        numericTotalsByHeader.put(headerName, existingTotal + numericValue);
                    }
                }
            }

            if (!rowHasData) {
                continue;
            }

            rowsWithData++;

            String referenceAo = getColumnValue(columns, idxReferenceAo);
            String referenceArticle = getColumnValue(columns, idxReferenceArticle);
            String description = getColumnValue(columns, idxDescription);
            Decimal quantite = parseDecimalSafe(getColumnValue(columns, idxQuantite));
            Decimal prixUnitaire = parseDecimalSafe(getColumnValue(columns, idxPrixUnitaire));
            Decimal totalHT = parseDecimalSafe(getColumnValue(columns, idxTotalHT));
            Decimal totalTTC = parseDecimalSafe(getColumnValue(columns, idxTotalTTC));
            Decimal tauxTVA = parseDecimalSafe(getColumnValue(columns, idxTVA));
            Decimal delaiLivraison = parseDecimalSafe(getColumnValue(columns, idxDelai));
            String devise = getColumnValue(columns, idxDevise);
            String paiement = getColumnValue(columns, idxPaiement);
            String validite = getColumnValue(columns, idxValidite);
            String commentaire = getColumnValue(columns, idxCommentaire);

            if (totalHT == null && quantite != null && prixUnitaire != null) {
                totalHT = quantite * prixUnitaire;
            }

            if (totalTTC == null && totalHT != null && tauxTVA != null) {
                totalTTC = totalHT * (1 + (tauxTVA / 100));
            }

            if (totalHT != null) {
                totalHTGlobal += totalHT;
            }

            if (totalTTC != null) {
                totalTTCGlobal += totalTTC;
            }

            if (totalHT != null && totalTTC != null) {
                totalTVAGlobal += (totalTTC - totalHT);
            }

            if (delaiLivraison != null) {
                sumDelai += delaiLivraison;
                delaiCount++;
            }

            if (String.isNotBlank(devise)) {
                currencies.add(devise);
            }

            if (String.isNotBlank(paiement)) {
                paymentTerms.add(paiement);
            }

            if (String.isNotBlank(validite)) {
                validityTerms.add(validite);
            }

            Boolean isConform = String.isNotBlank(description) && quantite != null && (totalTTC != null || totalHT != null);
            if (isConform) {
                conformRows++;
            }

            if (lineItemsPreview.size() < 8) {
                Map<String, Object> rawValues = new Map<String, Object>();
                for (Integer c = 0; c < normalizedHeaders.size(); c++) {
                    String headerName = normalizedHeaders[c];
                    String rawValue = c < columns.size() ? columns[c] : '';
                    rawValues.put(headerName, rawValue == null ? '' : rawValue.trim());
                }

                Map<String, Object> lineItem = new Map<String, Object>{
                    'referenceAo' => referenceAo,
                    'referenceArticle' => referenceArticle,
                    'reference' => String.isNotBlank(referenceArticle) ? referenceArticle : referenceAo,
                    'description' => description,
                    'quantite' => quantite,
                    'prixUnitaire' => prixUnitaire,
                    'totalHT' => totalHT,
                    'tauxTVA' => tauxTVA,
                    'totalTTC' => totalTTC,
                    'delaiLivraison' => delaiLivraison,
                    'devise' => devise,
                    'commentaire' => commentaire,
                    'conforme' => isConform,
                    'rawValues' => rawValues
                };
                lineItemsPreview.add(lineItem);
            }
        }

        fr.totalTTC = totalTTCGlobal > 0 ? totalTTCGlobal : fr.totalTTC;

        Integer totalCells = rowsWithData * normalizedHeaders.size();
        Decimal completenessPercent = totalCells > 0
            ? (Decimal.valueOf(nonEmptyCellCount) * 100) / Decimal.valueOf(totalCells)
            : 0;

        Decimal conformityPercent = rowsWithData > 0
            ? (Decimal.valueOf(conformRows) * 100) / Decimal.valueOf(rowsWithData)
            : 0;

        Decimal avgDelai = delaiCount > 0 ? (sumDelai / delaiCount) : null;
        List<String> riskFlags = new List<String>();
        if (fr.totalTTC <= 0) riskFlags.add('Montant TTC introuvable');
        if (completenessPercent < 70) riskFlags.add('Données CSV incomplètes');
        if (currencies.size() > 1) riskFlags.add('Multi-devise détectée');
        if (avgDelai != null && avgDelai > 30) riskFlags.add('Délai moyen élevé');

        Map<String, Object> csvInsights = new Map<String, Object>{
            'headers' => normalizedHeaders,
            'columnsCount' => normalizedHeaders.size(),
            'rowsCount' => rowsWithData,
            'priceColumn' => priceColumnName,
            'sampleValues' => sampleValuesByHeader,
            'nonEmptyCounts' => nonEmptyCountsByHeader,
            'numericTotals' => numericTotalsByHeader,
            'completenessPercent' => completenessPercent.setScale(2),
            'aggregates' => new Map<String, Object>{
                'totalHT' => totalHTGlobal,
                'totalTTC' => totalTTCGlobal,
                'totalTVA' => totalTVAGlobal,
                'avgDelaiLivraison' => avgDelai,
                'conformityPercent' => conformityPercent.setScale(2),
                'currencies' => new List<String>(currencies),
                'paymentTerms' => new List<String>(paymentTerms),
                'validityTerms' => new List<String>(validityTerms)
            },
            'riskFlags' => riskFlags,
            'lineItemsPreview' => lineItemsPreview
        };
        fr.details = JSON.serialize(csvInsights);
        
        fr.statut = (fr.totalTTC > 0) ? 'Analysé' : 'Erreur Format';
        return fr;
    }

    private static Integer findColumnIndex(List<String> headersLower, List<String> keywords) {
        for (Integer i = 0; i < headersLower.size(); i++) {
            String header = headersLower[i] == null ? '' : headersLower[i].toLowerCase();
            for (String keyword : keywords) {
                if (header.contains(keyword)) {
                    return i;
                }
            }
        }
        return -1;
    }

    private static String getColumnValue(List<String> columns, Integer index) {
        if (index == null || index < 0 || index >= columns.size()) {
            return null;
        }

        String value = columns[index];
        return value == null ? null : value.trim();
    }

    private static List<String> splitCsvRows(String csvContent) {
        List<String> rows = new List<String>();
        if (String.isBlank(csvContent)) {
            return rows;
        }

        String normalizedContent = csvContent.replace('\r\n', '\n').replace('\r', '\n');
        for (String rawLine : normalizedContent.split('\n')) {
            if (String.isNotBlank(rawLine)) {
                rows.add(rawLine.trim());
            }
        }

        return rows;
    }

    private static String detectDelimiter(String headerLine) {
        if (String.isBlank(headerLine)) {
            return ',';
        }

        Integer semicolonCount = headerLine.length() - headerLine.replace(';', '').length();
        Integer commaCount = headerLine.length() - headerLine.replace(',', '').length();
        Integer tabCount = headerLine.length() - headerLine.replace('\t', '').length();

        if (tabCount > commaCount && tabCount > semicolonCount) {
            return '\t';
        }

        if (semicolonCount > commaCount) {
            return ';';
        }

        return ',';
    }

    private static List<String> splitCsvColumns(String line, String delimiter) {
        List<String> values = new List<String>();
        if (String.isBlank(line)) {
            return values;
        }

        if (delimiter == '\t') {
            values.addAll(line.split('\t', -1));
            return values;
        }

        String tokenizedLine = line;
        if (delimiter == ';') {
            values.addAll(tokenizedLine.split(';', -1));
        } else {
            values.addAll(tokenizedLine.split(',', -1));
        }

        return values;
    }

    private static Decimal parseDecimalSafe(String inputValue) {
        if (String.isBlank(inputValue)) {
            return null;
        }

        String normalizedValue = inputValue.replaceAll('[^0-9.,-]', '').replace(',', '.');
        if (String.isBlank(normalizedValue) || normalizedValue == '-' || normalizedValue == '.') {
            return null;
        }

        try {
            return Decimal.valueOf(normalizedValue);
        } catch (Exception e) {
            return null;
        }
    }

    private static String resolveSupplierDisplayName(String jsonStr, Soumission__c soumissionRecord) {
        String fallbackName = soumissionRecord == null ? null : soumissionRecord.Name;

        if (soumissionRecord != null && soumissionRecord.Compte_Fournisseur__r != null) {
            String supplierFromLookup = soumissionRecord.Compte_Fournisseur__r.Name;
            if (String.isNotBlank(supplierFromLookup)) {
                return supplierFromLookup;
            }
        }

        if (String.isBlank(jsonStr)) {
            return String.isBlank(fallbackName) ? 'Fournisseur' : fallbackName;
        }

        try {
            Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(jsonStr);
            List<String> keys = new List<String>{ 'fournisseur', 'fournisseurNom', 'nomFournisseur', 'supplier', 'supplierName', 'vendorName' };

            for (String key : keys) {
                if (jsonMap.containsKey(key) && jsonMap.get(key) != null) {
                    String value = String.valueOf(jsonMap.get(key)).trim();
                    if (String.isNotBlank(value)) {
                        return value;
                    }
                }
            }
        } catch (Exception e) {
            // Fallback sur le nom de soumission si la charge JSON est invalide.
        }

        return String.isBlank(fallbackName) ? 'Fournisseur' : fallbackName;
    }

    private static String parseFileIdFromJSON(String jsonStr) {
        if(String.isBlank(jsonStr)) return null;
        Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(jsonStr);
        Object grilleObj = jsonMap.get('Grille des prix');
        if (grilleObj instanceof Map<String, Object>) return (String)((Map<String, Object>) grilleObj).get('fileId');
        return (String)grilleObj;
    }

    @AuraEnabled
    public static Id saveComparativeFile(String fileName, String fileContent) {
        try {
            // Create ContentVersion
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.PathOnClient = '/' + fileName;
            // Excel on Windows reads UTF-8 CSVs more reliably when a BOM is present.
            cv.VersionData = Blob.valueOf('\uFEFF' + fileContent);
            cv.IsMajorVersion = true;
            insert cv;

            // Retrieve ContentDocumentId from ContentVersion
            ContentVersion createdCV = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
            return createdCV.ContentDocumentId;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors de la création du fichier: ' + e.getMessage());
        }
    }
}