public without sharing class ARFScannerService {

    // =========================================================================
    // PARTIE 1 : SCAN HYBRIDE (LWC -> OCR -> REGEX)
    // =========================================================================

    @AuraEnabled
    public static String scanDocumentLWC(Id recordId) {
        try {
            // 1. Validation & Récupération PDF
            if (recordId == null) throw new AuraHandledException('RecordId est null.');
            
            List<ContentDocumentLink> links = [
                SELECT ContentDocument.LatestPublishedVersion.VersionData 
                FROM ContentDocumentLink 
                WHERE LinkedEntityId = :recordId 
                ORDER BY SystemModstamp DESC LIMIT 1
            ];

            if (links.isEmpty()) throw new AuraHandledException('Aucun document PDF trouvé.');

            // 2. Conversion & Appel OCR
            String base64Data = EncodingUtil.base64Encode(links[0].ContentDocument.LatestPublishedVersion.VersionData);
            String rawText = getRawTextFromOCR(base64Data);

            if (String.isBlank(rawText)) throw new AuraHandledException('Lecture impossible : document vide ou flou.');

            // 3. Nettoyage du texte (suppression des caractères bizarres de l'OCR)
            rawText = rawText.replaceAll('[^\\x00-\\x7F]', ' ') // Garde uniquement ASCII
                             .replaceAll('\\s+', ' ')           // Remplace sauts de ligne par espace
                             .trim(); 

            System.debug('>>> TEXTE FINAL POUR REGEX : ' + rawText);

            // 4. Extraction par Regex Intelligente
            return parseARFText(rawText);

        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Extraction SANS IA : Utilise des motifs Regex souples pour trouver les données
     * Version V3 - Ultra-robuste pour gérer les erreurs OCR courantes
     */
    private static String parseARFText(String text) {
        Map<String, Object> result = new Map<String, Object>();
        
        // Initialisation (Valeurs par défaut vides pour ne pas avoir de null dans le LWC)
        result.put('IdentifiantCommunEntreprise__c', '');
        result.put('NumeroRegistreCommerce__c', '');
        result.put('NumeroDidentificationFiscale__c', '');
        result.put('NumeroDidentificationTaxePro__c', '');
        result.put('NumeroAttestation__c', '');
        result.put('DateEdition__c', '');
        result.put('DateDebut__c', '');
        result.put('DateReceptionDemande__c', '');
        result.put('EstEnRegularite__c', false);
        result.put('NestPasEnRegle__c', false);
        result.put('AConstiteDesGarantiesSuffisante__c', false);

        // --- 0. NETTOYAGE PRÉALABLE ---
        // Normalise les espaces multiples, supprime caractères spéciaux parasites
        String cleanText = text.replaceAll('\\s+', ' ')
                               .replaceAll('[:\\-_]', ' ')  // Remplace : - _ par espaces
                               .trim();
        
        System.debug('>>> TEXTE NETTOYÉ : ' + cleanText);

        // --- 1. ICE (15 chiffres) ---
        // Stratégie multi-niveaux pour trouver l'ICE
        String iceValue = '';
        
        // Niveau 1 : Après le mot "ICE" (OCR peut mettre des espaces dans les chiffres)
        Matcher mIce1 = Pattern.compile('(?i)I\\s*C\\s*E[^0-9]{0,15}(\\d[\\d\\s]{10,25})').matcher(cleanText);
        if (mIce1.find()) {
            iceValue = mIce1.group(1).replaceAll('[^0-9]', '');
        }
        
        // Niveau 2 : Après "Entreprise" ou "Commun"
        if (String.isBlank(iceValue) || iceValue.length() < 15) {
            Matcher mIce2 = Pattern.compile('(?i)(?:entreprise|commun)[^0-9]{0,20}(\\d[\\d\\s]{10,25})').matcher(cleanText);
            if (mIce2.find()) {
                String candidate = mIce2.group(1).replaceAll('[^0-9]', '');
                if (candidate.length() >= 15) iceValue = candidate;
            }
        }
        
        // Niveau 3 : Cherche la plus longue séquence de 15+ chiffres
        if (String.isBlank(iceValue) || iceValue.length() < 15) {
            Matcher mIce3 = Pattern.compile('(\\d{15,})').matcher(text.replaceAll('\\s', ''));
            if (mIce3.find()) {
                iceValue = mIce3.group(1);
            }
        }
        
        // Nettoyer et prendre exactement 15 chiffres
        if (String.isNotBlank(iceValue) && iceValue.length() >= 15) {
            result.put('IdentifiantCommunEntreprise__c', iceValue.substring(0, 15));
        }

        // --- 2. Numéro Attestation (format: XXX|YYYY|XXX) ---
        // L'OCR confond | avec l, I, 1, /, : ou espace
        // Cherche un pattern avec 3-6 chiffres, séparateur, 4 chiffres (année), séparateur, 3-6 chiffres
        Matcher mAtt = Pattern.compile('(\\d{3,6})\\s*[|/lI1:\\s]\\s*(\\d{4})\\s*[|/lI1:\\s]\\s*(\\d{3,6})').matcher(cleanText);
        if (mAtt.find()) {
            String attestNum = mAtt.group(1) + '|' + mAtt.group(2) + '|' + mAtt.group(3);
            result.put('NumeroAttestation__c', attestNum);
        } else {
            // Fallback : cherche près du mot "attestation" ou "numero"
            Matcher mAtt2 = Pattern.compile('(?i)(?:attestation|num[eé]ro)[^0-9]{0,30}(\\d{3,6})[^0-9]+(\\d{4})[^0-9]+(\\d{3,6})').matcher(cleanText);
            if (mAtt2.find()) {
                result.put('NumeroAttestation__c', mAtt2.group(1) + '|' + mAtt2.group(2) + '|' + mAtt2.group(3));
            }
        }

        // --- 3. RC (Registre Commerce) ---
        // Cherche après RC, R.C, Registre, Commerce, Casablanca, Rabat, etc.
        String rcValue = '';
        List<Pattern> rcPatterns = new List<Pattern>{
            Pattern.compile('(?i)R\\.?\\s*C[^0-9]{0,25}(\\d{4,8})'),
            Pattern.compile('(?i)registre[^0-9]{0,30}commerce[^0-9]{0,20}(\\d{4,8})'),
            Pattern.compile('(?i)(?:casablanca|rabat|tanger|marrakech|fes|agadir)[^0-9]{0,15}(\\d{4,8})')
        };
        for (Pattern p : rcPatterns) {
            if (String.isBlank(rcValue)) {
                Matcher m = p.matcher(cleanText);
                if (m.find()) rcValue = m.group(1);
            }
        }
        if (String.isNotBlank(rcValue)) {
            result.put('NumeroRegistreCommerce__c', rcValue.trim());
        }

        // --- 4. IF (Identifiant Fiscal) ---
        // Cherche 7-9 chiffres après IF, I.F, Fiscal, Identification
        String ifValue = '';
        List<Pattern> ifPatterns = new List<Pattern>{
            Pattern.compile('(?i)I\\.?\\s*F[^0-9]{0,25}(\\d{7,9})'),
            Pattern.compile('(?i)fiscal[^0-9]{0,20}(\\d{7,9})'),
            Pattern.compile('(?i)identification[^0-9]{0,25}(\\d{7,9})')
        };
        for (Pattern p : ifPatterns) {
            if (String.isBlank(ifValue)) {
                Matcher m = p.matcher(cleanText);
                if (m.find()) ifValue = m.group(1);
            }
        }
        if (String.isNotBlank(ifValue)) {
            result.put('NumeroDidentificationFiscale__c', ifValue.trim());
        }

        // --- 5. TP (Taxe Professionnelle) ---
        // Cherche 7-9 chiffres après TP, T.P, Taxe, Professionnelle
        String tpValue = '';
        List<Pattern> tpPatterns = new List<Pattern>{
            Pattern.compile('(?i)T\\.?\\s*P[^0-9]{0,25}(\\d{7,9})'),
            Pattern.compile('(?i)taxe[^0-9]{0,25}pro[^0-9]{0,15}(\\d{7,9})'),
            Pattern.compile('(?i)professionnelle[^0-9]{0,20}(\\d{7,9})')
        };
        for (Pattern p : tpPatterns) {
            if (String.isBlank(tpValue)) {
                Matcher m = p.matcher(cleanText);
                if (m.find()) tpValue = m.group(1);
            }
        }
        if (String.isNotBlank(tpValue)) {
            result.put('NumeroDidentificationTaxePro__c', tpValue.trim());
        }

        // --- 6. Dates (formats: DD/MM/YYYY, DD-MM-YYYY, DD MM YYYY) ---
        List<String> datesFound = new List<String>();
        
        // Pattern 1: Dates avec séparateurs
        Matcher mDate1 = Pattern.compile('(\\d{2})\\s*[/\\-\\.]\\s*(\\d{2})\\s*[/\\-\\.]\\s*(\\d{4})').matcher(text);
        while(mDate1.find()) {
            String dateStr = mDate1.group(1) + '-' + mDate1.group(2) + '-' + mDate1.group(3);
            if (!datesFound.contains(dateStr)) datesFound.add(dateStr);
        }
        
        // Pattern 2: Dates textuelles (19 décembre 2023)
        Map<String, String> moisMap = new Map<String, String>{
            'janvier' => '01', 'fevrier' => '02', 'février' => '02', 'mars' => '03',
            'avril' => '04', 'mai' => '05', 'juin' => '06', 'juillet' => '07',
            'aout' => '08', 'août' => '08', 'septembre' => '09', 'octobre' => '10',
            'novembre' => '11', 'decembre' => '12', 'décembre' => '12',
            'jan' => '01', 'fev' => '02', 'fév' => '02', 'mar' => '03', 'avr' => '04',
            'jui' => '06', 'jul' => '07', 'sep' => '09', 'oct' => '10', 'nov' => '11', 'dec' => '12', 'déc' => '12'
        };
        
        Matcher mDate2 = Pattern.compile('(?i)(\\d{1,2})\\s*(?:er)?\\s*(janvier|fevrier|février|mars|avril|mai|juin|juillet|aout|août|septembre|octobre|novembre|decembre|décembre|jan|fev|fév|mar|avr|jui|jul|sep|oct|nov|dec|déc)\\s*(\\d{4})').matcher(text);
        while(mDate2.find()) {
            String jour = mDate2.group(1).length() == 1 ? '0' + mDate2.group(1) : mDate2.group(1);
            String mois = moisMap.get(mDate2.group(2).toLowerCase());
            if (mois != null) {
                String dateStr = jour + '-' + mois + '-' + mDate2.group(3);
                if (!datesFound.contains(dateStr)) datesFound.add(dateStr);
            }
        }
        
        System.debug('>>> DATES TROUVÉES : ' + datesFound);
        
        if(!datesFound.isEmpty()) {
            // Première date = Réception (généralement en haut du document)
            result.put('DateReceptionDemande__c', formatDateForSF(datesFound[0]));
            // Dernière date = Édition (généralement en bas du document)
            String dateEd = formatDateForSF(datesFound[datesFound.size()-1]);
            result.put('DateEdition__c', dateEd);
            result.put('DateDebut__c', dateEd); // Même valeur que Date Edition
        }

        // --- 7. Détection des Checkboxes (Régularité Fiscale) ---
        // L'OCR lit les checkmarks (✓) comme : V, X, [X], [V], /, \, |, etc.
        // On cherche ces symboles AVANT les phrases spécifiques
        
        // Pattern pour détecter un checkmark OCR (caractères que l'OCR utilise pour ✓)
        // Cherche : V, X, /, \, |, [X], [V], √ dans les 5-15 caractères avant la phrase
        String checkPattern = '[VXx\\\\/|\\[\\]]{1,3}';
        
        // --- 7.1 EstEnRegularite__c ---
        // Phrase: "Est en règle, à la date de délivrance de l'attestation, au regard de ses obligations fiscales"
        Matcher mEnRegle = Pattern.compile('(?i)(' + checkPattern + ')\\s{0,10}Est\\s+en\\s+r[eè]gle').matcher(text);
        if (mEnRegle.find()) {
            result.put('EstEnRegularite__c', true);
            System.debug('>>> CHECKBOX TROUVÉE - Est en règle: ' + mEnRegle.group(1));
        } else {
            // Fallback: cherche si la phrase existe sans checkbox explicite
            // (certains docs ont le checkmark mal lu ou absent)
            Matcher mEnRegleFallback = Pattern.compile('(?i)Est\\s+en\\s+r[eè]gle.*?d[eé]livrance.*?attestation.*?obligations\\s+fiscales').matcher(text);
            if (mEnRegleFallback.find()) {
                // La phrase existe, on vérifie s'il n'y a pas un checkbox "N'est pas" coché
                result.put('EstEnRegularite__c', true);
            }
        }
        
        // --- 7.2 AConstiteDesGarantiesSuffisante__c ---
        // Phrase: "A constitué des garanties suffisantes, à la date de délivrance de cette attestation..."
        Matcher mGaranties = Pattern.compile('(?i)(' + checkPattern + ')\\s{0,10}A\\s+constitu[eé]\\s+des\\s+garanties\\s+suffisantes').matcher(text);
        if (mGaranties.find()) {
            result.put('AConstiteDesGarantiesSuffisante__c', true);
            System.debug('>>> CHECKBOX TROUVÉE - Garanties suffisantes: ' + mGaranties.group(1));
        } else {
            // Fallback: vérifie si la phrase "garanties suffisantes" + "recouvrement" existe avec checkmark après
            Matcher mGarantiesFallback = Pattern.compile('(?i)constitu[eé].*?garanties\\s+suffisantes.*?recouvrement').matcher(text);
            if (mGarantiesFallback.find()) {
                // Vérifie s'il y a un checkmark quelque part près de cette section
                if (text.toUpperCase().contains('GARANTIES SUFFISANTES')) {
                    // Cherche un pattern de checkbox dans les 50 caractères autour
                    Integer idx = text.toUpperCase().indexOf('GARANTIES SUFFISANTES');
                    if (idx > 0) {
                        String context = text.substring(Math.max(0, idx - 20), Math.min(text.length(), idx + 50));
                        if (Pattern.compile('[VXx\\\\/|]{1,2}').matcher(context).find()) {
                            result.put('AConstiteDesGarantiesSuffisante__c', true);
                        }
                    }
                }
            }
        }
        
        // --- 7.3 NestPasEnRegle__c ---
        // Phrase: "N'est pas en règle quant-aux obligations suivantes"
        Matcher mPasEnRegle = Pattern.compile('(?i)(' + checkPattern + ')\\s{0,10}N[\'\\s]*est\\s+pas\\s+en\\s+r[eè]gle').matcher(text);
        if (mPasEnRegle.find()) {
            result.put('NestPasEnRegle__c', true);
            result.put('EstEnRegularite__c', false);  // Mutuellement exclusif
            System.debug('>>> CHECKBOX TROUVÉE - N\'est pas en règle: ' + mPasEnRegle.group(1));
        }
        
        // --- 7.4 Logique de cohérence ---
        // Si aucune checkbox n'est détectée mais le document contient les phrases positives
        Boolean estEnRegleSet = (Boolean)result.get('EstEnRegularite__c');
        Boolean pasEnRegleSet = (Boolean)result.get('NestPasEnRegle__c');
        
        if (!estEnRegleSet && !pasEnRegleSet) {
            // Aucune checkbox détectée explicitement
            // Vérifie le contexte global du document
            String textUpper = text.toUpperCase();
            if (textUpper.contains('EST EN REGLE') || textUpper.contains('EST EN RÈGLE')) {
                result.put('EstEnRegularite__c', true);
            }
            if (textUpper.contains('N\'EST PAS EN REGLE') || textUpper.contains('N\'EST PAS EN RÈGLE')) {
                result.put('NestPasEnRegle__c', true);
            }
        }

        System.debug('>>> RÉSULTAT FINAL : ' + JSON.serialize(result));
        return JSON.serialize(result);
    }

    // Helper pour convertir DD-MM-YYYY en YYYY-MM-DD
    private static String formatDateForSF(String dateStr) {
        try {
            dateStr = dateStr.replace('/', '-');
            List<String> parts = dateStr.split('-');
            return parts[2] + '-' + parts[1] + '-' + parts[0];
        } catch(Exception e) { return ''; }
    }

    @AuraEnabled(cacheable=true)
    public static String getLatestPdfId(Id recordId) {
        try {
            List<ContentDocumentLink> links = [
                SELECT ContentDocumentId 
                FROM ContentDocumentLink 
                WHERE LinkedEntityId = :recordId 
                AND ContentDocument.FileType = 'PDF'
                ORDER BY SystemModstamp DESC LIMIT 1
            ];
            if (links.isEmpty()) return null;
            return links[0].ContentDocumentId;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // =========================================================================
    // PARTIE 2 : UPDATE (SAUVEGARDE)
    // =========================================================================

    @AuraEnabled
    public static void updateARFRecordLWC(Id recordId, Map<String, Object> data) {
        try {
            // CORRECTION CRITIQUE : Utilisation de newSObject pour éviter l'erreur "Invalid ID"
            SObject arf = recordId.getSObjectType().newSObject(recordId);
            
            // Assignation dynamique des champs
            if (hasVal(data, 'IdentifiantCommunEntreprise__c')) arf.put('IdentifiantCommunEntreprise__c', (String)data.get('IdentifiantCommunEntreprise__c'));
            if (hasVal(data, 'NumeroRegistreCommerce__c')) arf.put('NumeroRegistreCommerce__c', (String)data.get('NumeroRegistreCommerce__c'));
            if (hasVal(data, 'NumeroDidentificationFiscale__c')) arf.put('NumeroDidentificationFiscale__c', (String)data.get('NumeroDidentificationFiscale__c'));
            if (hasVal(data, 'NumeroDidentificationTaxePro__c')) arf.put('NumeroDidentificationTaxePro__c', (String)data.get('NumeroDidentificationTaxePro__c'));
            if (hasVal(data, 'NumeroAttestation__c')) arf.put('NumeroAttestation__c', (String)data.get('NumeroAttestation__c'));
            
            if (data.containsKey('EstEnRegularite__c')) arf.put('EstEnRegularite__c', (Boolean)data.get('EstEnRegularite__c'));
            if (data.containsKey('NestPasEnRegle__c')) arf.put('NestPasEnRegle__c', (Boolean)data.get('NestPasEnRegle__c'));

            // Dates
            if (hasVal(data, 'DateEdition__c')) arf.put('DateEdition__c', Date.valueOf((String)data.get('DateEdition__c')));
            if (hasVal(data, 'DateDebut__c')) arf.put('DateDebut__c', Date.valueOf((String)data.get('DateDebut__c')));
            if (hasVal(data, 'DateReceptionDemande__c')) arf.put('DateReceptionDemande__c', Date.valueOf((String)data.get('DateReceptionDemande__c')));

            update arf;

        } catch (Exception e) {
            throw new AuraHandledException('Erreur Sauvegarde : ' + e.getMessage());
        }
    }

    // Helper pour vérifier si une donnée existe dans la Map
    private static Boolean hasVal(Map<String, Object> data, String key) {
        return data.containsKey(key) && String.isNotBlank((String)data.get(key));
    }

    // =========================================================================
    // PARTIE 3 : OCR (Moteur Existant - NE PAS TOUCHER)
    // =========================================================================
    
    private static String getRawTextFromOCR(String base64Data) {
        String apiKey = System.Label.OCR_Space_Key;
        if (String.isBlank(apiKey)) throw new CalloutException('Clé API OCR manquante.');

        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://api.ocr.space/parse/image');
        req.setMethod('POST');
        req.setHeader('apikey', apiKey);
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        // OCREngine=2 est plus précis pour les documents structurés
        // detectOrientation=true corrige les documents mal orientés
        // isTable=true aide à mieux détecter les tableaux/formulaires
        req.setBody('language=fre&isOverlayRequired=false&OCREngine=2&scale=true&detectOrientation=true&isTable=true&base64Image=data:application/pdf;base64,' + EncodingUtil.urlEncode(base64Data, 'UTF-8'));
        req.setTimeout(120000);

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            Map<String, Object> r = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            List<Object> pr = (List<Object>) r.get('ParsedResults');
            if (pr != null && !pr.isEmpty()) {
                return (String) ((Map<String, Object>) pr[0]).get('ParsedText');
            }
        }
        return '';
    }
}