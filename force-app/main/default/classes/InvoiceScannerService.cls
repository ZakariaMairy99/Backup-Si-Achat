public without sharing class InvoiceScannerService {

    @AuraEnabled
    public static Map<String, Object> scanInvoiceHeader(Id documentId) {
        try {
            ContentVersion cv = [SELECT VersionData, FileExtension FROM ContentVersion WHERE ContentDocumentId = :documentId AND IsLatest = true LIMIT 1];
            String fileExt = cv.FileExtension != null ? cv.FileExtension.toLowerCase() : 'pdf';
            String base64DataOriginal = EncodingUtil.base64Encode(cv.VersionData);
            return processOCR(base64DataOriginal, fileExt);
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors du scan de la facture (Id): ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Map<String, Object> scanInvoiceHeaderBase64(String base64Data, String fileExt) {
        try {
            return processOCR(base64Data, fileExt);
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors du scan de la facture (Base64): ' + e.getMessage());
        }
    }

    private static Map<String, Object> processOCR(String base64DataOriginal, String fileExt) {
        // 1. Formatage du Base64
        String mimeType = fileExt == 'pdf' ? 'application/pdf' : 'image/' + (fileExt == 'jpg' ? 'jpeg' : fileExt);
        String base64Data = 'data:' + mimeType + ';base64,' + base64DataOriginal;
        
        // 2. Préparation de la requête OCR.space
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://api.ocr.space/parse/image');
            req.setMethod('POST');
        // Protection contre le Label système non trouvé (si la clé API n'est pas définie dans System.Label.OCR_Space_Key)
        String apiKey = '';
        try {
            apiKey = System.Label.OCR_Space_Key;
        } catch (Exception e) {
            apiKey = 'helloworld'; // Clé gratuite de fallback ou une clé de test 
            // IMPORTANT: Vous devrez mettre ici votre vraie clé API si l'étiquette personnalisée n'existe pas.
            // ex : apiKey = 'K83908xxx';
        }
        
        if (String.isBlank(apiKey)) apiKey = 'helloworld';
        
        req.setHeader('apikey', apiKey);
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        req.setTimeout(120000);
        
        String body =
            'language=fre' +
            '&isOverlayRequired=false' +
            '&OCREngine=2' +
            '&scale=true' +
            '&detectOrientation=true' +
            '&isTable=true' +
            '&base64Image=' + EncodingUtil.urlEncode(base64Data, 'UTF-8');
        req.setBody(body);
        
        // 3. Appel API HTTP
        Http http = new Http();
        HttpResponse res;
        try {
             res = http.send(req);
        } catch(System.CalloutException ex) {
             throw new AuraHandledException('L\'appel (Callout) à OCR.space a échoué. Assurez-vous que les "Paramètres de site distant" (Remote Site Settings) autorisent https://api.ocr.space : ' + ex.getMessage());
        }

        if (res.getStatusCode() != 200) {
            throw new CalloutException('Erreur HTTP ' + res.getStatusCode() + ' depuis OCR.space : ' + res.getBody());
        }
        
        String responseBody = res.getBody();
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        
        // Gestion de l'erreur JSON d'OCR.space
        Boolean isError = (Boolean) responseMap.get('IsErroredOnProcessing');
        if (isError != null && isError) {
             List<Object> errorMessages = (List<Object>) responseMap.get('ErrorMessage');
             String errStr = errorMessages != null && !errorMessages.isEmpty() ? String.valueOf(errorMessages[0]) : 'Erreur inconnue';
             throw new CalloutException('L\'API OCR s\'est bloquée sur le fichier: ' + errStr);
        }

        List<Object> parsedResults = (List<Object>) responseMap.get('ParsedResults');
            
        if (parsedResults == null || parsedResults.isEmpty()) {
                throw new CalloutException('Aucun texte extrait par l\'OCR.');
            }
            
            Map<String, Object> firstResult = (Map<String, Object>) parsedResults[0];
            String parsedText = (String) firstResult.get('ParsedText');
            
            if (String.isBlank(parsedText)) {
                throw new CalloutException('Le texte extrait est vide.');
            }
            
            // LOGS: Afficher le texte brut pour debug OCR
            System.debug('====== TEXTE BRUT OCR ======');
            System.debug(parsedText);
            System.debug('============================');
            
            // 4. Extraction Regex (version robuste avec fallback)
            Map<String, Object> extractedData = new Map<String, Object>();
            
            // On renvoie le texte brut pour débuguer côté navigateur LWC
            extractedData.put('debugText', parsedText);

            String normalizedText = normalizeText(parsedText);
            extractedData.put('debugNormalizedText', normalizedText);

            // Numéro de facture: privilégier un vrai format de référence (ex: 40/34, FAC-2026-001).
            String invoiceNumber = extractInvoiceNumber(normalizedText);
            if (String.isNotBlank(invoiceNumber)) {
                extractedData.put('SupplierInvoiceNumber__c', invoiceNumber);
            }

            // Numéro de Bon de Commande
            String bcNumber = extractFirstMatch(new List<String>{
                '(?i)BC\\s*[:\\-]?\\s*(\\d{6,})',
                '(?i)Bon\\s*de\\s*commande\\s*[:\\-]?\\s*(\\d{6,})'
            }, normalizedText);
            if (String.isNotBlank(bcNumber)) {
                extractedData.put('OrderFormNumber__c', bcNumber);
            }

            // Date de dépôt
            String rawDate = extractFirstMatch(new List<String>{
                '(?i)Date\\s*[:\\-]?\\s*(\\d{1,2}[\\/\\-]\\d{1,2}[\\/\\-]\\d{2,4})',
                '(?i)Date\\s*facture\\s*[:\\-]?\\s*(\\d{1,2}[\\/\\-]\\d{1,2}[\\/\\-]\\d{2,4})'
            }, normalizedText);
            String isoDate = toIsoDate(rawDate);
            if (String.isNotBlank(isoDate)) {
                extractedData.put('DateDepot__c', isoDate);
            }

            // Montants (HT, TVA, TTC)
            Decimal amountHT = extractAmountByPatterns(new List<String>{
                '(?i)Total\\s*HT\\s*[:\\-]?\\s*(\\d[\\d\\s\\.,]*)',
                '(?i)Total\\s*HT[^\\d\\n]{0,20}(\\d[\\d\\s\\.,]*)',
                '(?i)Montant\\s*HT\\s*[:\\-]?\\s*(\\d[\\d\\s\\.,]*)'
            }, normalizedText);

            Decimal amountVAT = extractAmountByPatterns(new List<String>{
                '(?im)^\\s*TVA\\s*\\d{1,2}%\\s*[:\\-]?\\s*(\\d[\\d\\s\\.,]*)\\s*(?:DH)?\\s*$',
                '(?im)^\\s*TVA[^\\n\\r]*?(\\d[\\d\\s\\.,]*)\\s*(?:DH)?\\s*$',
                '(?i)Montant\\s*TVA\\s*[:\\-]?\\s*(\\d[\\d\\s\\.,]*)'
            }, normalizedText);

            Decimal amountTTC = extractAmountByPatterns(new List<String>{
                '(?i)Total\\s*TTC\\s*[:\\-]?\\s*(\\d[\\d\\s\\.,]*)',
                '(?i)Net\\s*[aà]\\s*payer\\s*[:\\-]?\\s*(\\d[\\d\\s\\.,]*)',
                '(?i)Total\\s*\\(\\s*DH\\s*\\)\\s*[:\\-]?\\s*(\\d[\\d\\s\\.,]*)',
                '(?i)Total\\s+([\\d\\s\\.,]+)(?:\\s*DH)?'
            }, normalizedText);

            List<Decimal> allAmounts = filterReasonableAmounts(extractAllAmounts(normalizedText));

            // Fallback TTC: sur certaines factures, le total TTC est le plus grand montant trouvé
            if (amountTTC == null) {
                amountTTC = extractLastCurrencyAmount(normalizedText);
            }

            if (amountTTC == null && !allAmounts.isEmpty()) {
                Decimal maxValue = allAmounts[0];
                for (Decimal d : allAmounts) {
                    if (d > maxValue) maxValue = d;
                }
                amountTTC = maxValue;
            }

            // Fallback TVA: si HT et TTC sont trouvés mais pas TVA
            if (amountVAT == null && amountHT != null && amountTTC != null && amountTTC >= amountHT) {
                amountVAT = amountTTC - amountHT;
            }

            // Fallback HT/TVA: déduire à partir des montants candidats du texte OCR.
            if ((amountHT == null || amountVAT == null) && !allAmounts.isEmpty() && amountTTC != null) {
                Map<String, Decimal> inferred = inferHtVatFromCandidates(allAmounts, amountTTC);
                if (amountHT == null) amountHT = inferred.get('HT');
                if (amountVAT == null) amountVAT = inferred.get('VAT');
            }

            extractedData.put('TotalAmountHT__c', amountHT);
            extractedData.put('TotalVATAmount__c', amountVAT);
            extractedData.put('TotalAmountTTC__c', amountTTC);
            
            return extractedData;
    }

    private static String normalizeText(String text) {
        if (String.isBlank(text)) return '';
        String normalized = text.replace('\r', '\n');
        normalized = normalized.replaceAll('[\t]+', ' ');
        normalized = normalized.replaceAll(' +', ' ');
        // Corrections fréquentes OCR pour stabiliser les regex métier.
        normalized = normalized.replaceAll('(?i)Facturent', 'Facture n');
        normalized = normalized.replaceAll('(?i)Facturen[°ºo]?', 'Facture n');
        return normalized;
    }

    private static String extractFirstMatch(List<String> patterns, String text) {
        for (String p : patterns) {
            Matcher m = Pattern.compile(p).matcher(text);
            if (m.find()) {
                return m.group(1) != null ? m.group(1).trim() : null;
            }
        }
        return null;
    }

    private static String extractInvoiceNumber(String text) {
        if (String.isBlank(text)) return null;

        List<String> patterns = new List<String>{
            '(?i)Factur\\w*\\s*n[°ºo]?\\s*[:\\-]?\\s*([A-Z0-9][A-Z0-9\\-/]+)',
            '(?i)N[°ºo]\\s*Factur\\w*\\s*[:\\-]?\\s*([A-Z0-9][A-Z0-9\\-/]+)',
            '(?i)Num[eé]ro\\s*de\\s*facture\\s*[:\\-]?\\s*([A-Z0-9][A-Z0-9\\-/]+)',
            '(?i)Facture\\s*[:\\-]?\\s*([A-Z0-9]+/[A-Z0-9]+)'
        };

        String candidate = extractFirstMatch(patterns, text);
        if (String.isBlank(candidate)) return null;

        String cleaned = candidate.trim();
        if (Pattern.compile('(?i)^(client|date|atlas|bc)$').matcher(cleaned).matches()) {
            return null;
        }
        return cleaned;
    }

    private static Decimal extractAmountByPatterns(List<String> patterns, String text) {
        for (String p : patterns) {
            Matcher m = Pattern.compile(p).matcher(text);
            if (m.find()) {
                Decimal parsed = parseFlexibleDecimal(m.group(1));
                if (parsed != null) return parsed;
            }
        }
        return null;
    }

    private static List<Decimal> extractAllAmounts(String text) {
        List<Decimal> amounts = new List<Decimal>();
        Matcher m = Pattern.compile('(\\d{1,3}(?:[\\s\\.,]\\d{3})*(?:[\\.,]\\d{2})?|\\d+(?:[\\.,]\\d{2})?)').matcher(text);
        while (m.find()) {
            Decimal d = parseFlexibleDecimal(m.group(1));
            if (d != null) amounts.add(d);
        }
        return amounts;
    }

    private static List<Decimal> filterReasonableAmounts(List<Decimal> amounts) {
        List<Decimal> filtered = new List<Decimal>();
        for (Decimal d : amounts) {
            // Ignore les identifiants OCR (ICE, BC, RIB...) et les montants trop petits.
            if (d != null && d >= 10 && d <= 1000000) {
                filtered.add(d);
            }
        }
        return filtered;
    }

    private static Decimal extractLastCurrencyAmount(String text) {
        Decimal lastAmount;
        Matcher m = Pattern.compile('(?i)(\\d[\\d\\s\\.,]*)\\s*DH\\b').matcher(text);
        while (m.find()) {
            Decimal d = parseFlexibleDecimal(m.group(1));
            if (d != null) lastAmount = d;
        }
        return lastAmount;
    }

    private static Map<String, Decimal> inferHtVatFromCandidates(List<Decimal> candidates, Decimal amountTTC) {
        Map<String, Decimal> result = new Map<String, Decimal>{ 'HT' => null, 'VAT' => null };
        if (amountTTC == null || candidates == null || candidates.isEmpty()) {
            return result;
        }

        for (Decimal a : candidates) {
            for (Decimal b : candidates) {
                if (Math.abs((a + b) - amountTTC) <= 0.01) {
                    result.put('HT', a >= b ? a : b);
                    result.put('VAT', a >= b ? b : a);
                    return result;
                }
            }
        }

        if (candidates.size() >= 2) {
            List<Decimal> sorted = new List<Decimal>();
            sorted.addAll(candidates);
            sorted.sort();
            Decimal htGuess = sorted[sorted.size() - 2];
            Decimal vatGuess = amountTTC - htGuess;
            if (vatGuess >= 0) {
                result.put('HT', htGuess);
                result.put('VAT', vatGuess);
            }
        }

        return result;
    }

    private static Decimal parseFlexibleDecimal(String rawAmount) {
        if (String.isBlank(rawAmount)) return null;
        String cleaned = rawAmount.replaceAll('[^0-9,\\.]', '');
        if (String.isBlank(cleaned)) return null;

        Integer lastComma = cleaned.lastIndexOf(',');
        Integer lastDot = cleaned.lastIndexOf('.');

        if (lastComma >= 0 && lastDot >= 0) {
            // Le dernier séparateur rencontré est considéré décimal.
            if (lastComma > lastDot) {
                cleaned = cleaned.replace('.', '');
                cleaned = cleaned.replace(',', '.');
            } else {
                cleaned = cleaned.replace(',', '');
            }
        } else if (lastComma >= 0) {
            cleaned = cleaned.replace('.', '');
            cleaned = cleaned.replace(',', '.');
        } else {
            Integer dotCount = cleaned.length() - cleaned.replace('.', '').length();
            if (dotCount > 1) {
                cleaned = cleaned.replace('.', '');
            }
        }

        try {
            return Decimal.valueOf(cleaned);
        } catch (Exception ex) {
            return null;
        }
    }

    private static String toIsoDate(String rawDate) {
        if (String.isBlank(rawDate)) return null;
        String normalized = rawDate.replace('-', '/').replace('.', '/');
        List<String> parts = normalized.split('/');
        if (parts.size() != 3) return null;

        String day = parts[0].trim();
        String month = parts[1].trim();
        String year = parts[2].trim();

        if (day.length() == 1) day = '0' + day;
        if (month.length() == 1) month = '0' + month;
        if (year.length() == 2) year = '20' + year;

        if (day.length() != 2 || month.length() != 2 || year.length() != 4) return null;
        return year + '-' + month + '-' + day;
    }

    @AuraEnabled
    public static Map<String, Object> getOrderFormDetails(Id orderFormId) {
        try {
            Map<String, Object> result = new Map<String, Object>();
            
            // 1. Récupération du BC
            OrderForm__c order = [
                SELECT Id, TotalCostTTC__c 
                FROM OrderForm__c 
                WHERE Id = :orderFormId 
                LIMIT 1
            ];
            result.put('orderTotalTTC', order.TotalCostTTC__c);
            
            // 2. Récupération des lignes d'achat associées au BC
            List<String> pLineFields = new List<String>{
                'Id',
                'ProductName__c',
                'UnitPriceHT__c',
                'Quantity__c',
                'UnitOfMeasure__c',
                'PurchaseFamilyCode__c',
                'CostCenter__c',
                'Budget__c'
            };

            // Ajout optionnel pour rester compatible entre orgs (champ parfois absent sur PurchasingLine__c).
            Map<String, Schema.SObjectField> pLineFieldMap = PurchasingLine__c.SObjectType.getDescribe().fields.getMap();
            if (pLineFieldMap.containsKey('GeneralLedger__c')) {
                pLineFields.add('GeneralLedger__c');
            }

            String pLineQuery =
                'SELECT ' + String.join(pLineFields, ', ') +
                ' FROM PurchasingLine__c WHERE OrderForm__c = :orderFormId';

            List<SObject> pLines = Database.query(pLineQuery);
            result.put('purchasingLines', pLines);
            
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors de la récupération des détails du BC: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Id createFactureAndLines(Map<String, Object> invoiceData, List<Map<String, Object>> linesData) {
        Savepoint sp = Database.setSavepoint();
        try {
            // 1. Création de l'en-tête de la facture
            Invoice__c newInvoice = new Invoice__c();
            
            if (invoiceData.containsKey('OrderForm__c')) {
                newInvoice.OrderForm__c = (Id) invoiceData.get('OrderForm__c');
            }
            if (invoiceData.containsKey('SupplierInvoiceNumber__c')) {
                newInvoice.SupplierInvoiceNumber__c = (String) invoiceData.get('SupplierInvoiceNumber__c');
            }
            if (invoiceData.containsKey('DateDepot__c') && invoiceData.get('DateDepot__c') != null) {
                newInvoice.DateDepot__c = Date.valueOf((String) invoiceData.get('DateDepot__c'));
            }
            
            /* 
               ATTENTION : Ces champs sont calculés (Formules/Rollups) dans Salesforce. 
               Ils ont été sortis du DML "insert" pour éviter l'erreur : "Field is not writeable".
               
            if (invoiceData.containsKey('TotalAmountHT__c')) {
                newInvoice.TotalAmountHT__c = (Decimal) invoiceData.get('TotalAmountHT__c');
            }
            if (invoiceData.containsKey('TotalVATAmount__c')) {
                newInvoice.TotalVATAmount__c = (Decimal) invoiceData.get('TotalVATAmount__c');
            }
            if (invoiceData.containsKey('TotalAmountTTC__c')) {
                newInvoice.TotalAmountTTC__c = (Decimal) invoiceData.get('TotalAmountTTC__c');
            }
            if (invoiceData.containsKey('OrderFormTotalCostTTC__c')) {
                newInvoice.OrderFormTotalCostTTC__c = (Decimal) invoiceData.get('OrderFormTotalCostTTC__c');
            }
            */
            
            insert newInvoice;
            
            // 2. Création des lignes de facture
            List<InvoiceLine__c> invoiceLinesToInsert = new List<InvoiceLine__c>();
            
            if (linesData != null && !linesData.isEmpty()) {
                for (Map<String, Object> lineMap : linesData) {
                    InvoiceLine__c iLine = new InvoiceLine__c();
                    iLine.Invoice__c = newInvoice.Id; // Liaison avec la facture parente
                    
                    if (lineMap.containsKey('ProductName__c')) {
                        iLine.ProductName__c = (String) lineMap.get('ProductName__c');
                    }
                    if (lineMap.containsKey('UnitPriceHT__c')) {
                        iLine.UnitPriceHT__c = (Decimal) lineMap.get('UnitPriceHT__c');
                    }
                    if (lineMap.containsKey('Quantity__c')) {
                        iLine.Quantity__c = (Decimal) lineMap.get('Quantity__c');
                    }
                    if (lineMap.containsKey('UnitOfMeasure__c')) {
                        iLine.UnitOfMeasure__c = (String) lineMap.get('UnitOfMeasure__c');
                    }
                    if (lineMap.containsKey('PurchaseFamilyCode__c')) {
                        iLine.PurchaseFamilyCode__c = (String) lineMap.get('PurchaseFamilyCode__c');
                    }
                    if (lineMap.containsKey('CostCenter__c')) {
                        iLine.CostCenter__c = (String) lineMap.get('CostCenter__c');
                    }
                    if (lineMap.containsKey('GeneralLedger__c')) {
                        setFieldIfCreateable(iLine, 'GeneralLedger__c', lineMap.get('GeneralLedger__c'));
                    }
                    if (lineMap.containsKey('Budget__c')) {
                        iLine.Budget__c = (String) lineMap.get('Budget__c');
                    }
                    
                    invoiceLinesToInsert.add(iLine);
                }
                
                if (!invoiceLinesToInsert.isEmpty()) {
                    insert invoiceLinesToInsert;
                }
            }
            
            return newInvoice.Id;
            
        } catch (Exception e) {
            Database.rollback(sp);
            throw new AuraHandledException('Erreur lors de la création de la facture et de ses lignes: ' + e.getMessage());
        }
    }

    private static void setFieldIfCreateable(SObject targetRecord, String fieldApiName, Object value) {
        if (targetRecord == null || String.isBlank(fieldApiName) || value == null) {
            return;
        }

        Map<String, Schema.SObjectField> fieldsMap = targetRecord.getSObjectType().getDescribe().fields.getMap();
        if (!fieldsMap.containsKey(fieldApiName)) {
            return;
        }

        Schema.DescribeFieldResult fieldDesc = fieldsMap.get(fieldApiName).getDescribe();
        if (fieldDesc.isCreateable()) {
            targetRecord.put(fieldApiName, value);
        }
    }
}