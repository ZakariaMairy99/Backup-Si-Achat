public without sharing class ARFAgentScannerService {

    @AuraEnabled
    public static void scanWithAgentforce(Id recordId) {
        try {
            // 1. Validation & Récupération PDF
            if (recordId == null) throw new AuraHandledException('RecordId est null.');
            
            // Récupérer le lien du document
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

            // 3. Appel à Einstein pour extraction structurée via Prompt Template
            String extractedJson = callEinsteinPromptTemplate(rawText);
            
            if (String.isBlank(extractedJson)) throw new AuraHandledException('L\'analyse IA n\'a retourné aucune donnée.');

            // 4. Update de l'enregistrement
            updateRecord(recordId, extractedJson);

        } catch (Exception e) {
            System.debug('ERROR: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('Erreur : ' + e.getMessage());
        }
    }

    private static String callEinsteinPromptTemplate(String documentText) {
        try {
            // Configuration de l'entrée pour le Prompt Template
            ConnectApi.EinsteinPromptTemplateGenerationsInput promptInput = new ConnectApi.EinsteinPromptTemplateGenerationsInput();
            
            // Map des inputs (doit correspondre aux variables définies dans le Template Builder)
            Map<String, ConnectApi.WrappedValue> inputParams = new Map<String, ConnectApi.WrappedValue>();
            
            // Création de la valeur wrapper pour le texte
            ConnectApi.WrappedValue textValue = new ConnectApi.WrappedValue();
            textValue.value = documentText;
            inputParams.put('DocumentText', textValue);
            
            promptInput.inputParams = inputParams;
            promptInput.isPreview = false; // Execution réelle

            // Appel au Prompt Template "ARF_Extractor"
            // Note: Le nom devName doit correspondre exactement au nom API du template
            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation response = 
                ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate('ARF_Extractor', promptInput);

            // Récupération de la réponse générée
            if (response.generations != null && !response.generations.isEmpty()) {
                String generatedText = response.generations[0].text;
                // Nettoyage éventuel du markdown json ```json ... ```
                generatedText = generatedText.replaceAll('```json', '').replaceAll('```', '').trim();
                return generatedText;
            }
            return null;

        } catch (Exception e) {
            System.debug('Einstein Error: ' + e.getMessage());
            // En cas d'erreur ou si l'org n'a pas Einstein activé, on pourrait fallback sur le regex
            // Pour l'instant on remonte l'erreur
            throw e;
        }
    }

    private static void updateRecord(Id recordId, String jsonResult) {
        Map<String, Object> data = (Map<String, Object>) JSON.deserializeUntyped(jsonResult);
        
        SObject arf = recordId.getSObjectType().newSObject(recordId);

        // Mapping Champs (Assurez-vous que les clés JSON du prompt correspondent)
        if (hasVal(data, 'IdentifiantCommunEntreprise__c')) arf.put('IdentifiantCommunEntreprise__c', (String)data.get('IdentifiantCommunEntreprise__c'));
        if (hasVal(data, 'NumeroRegistreCommerce__c')) arf.put('NumeroRegistreCommerce__c', (String)data.get('NumeroRegistreCommerce__c'));
        if (hasVal(data, 'NumeroDidentificationFiscale__c')) arf.put('NumeroDidentificationFiscale__c', (String)data.get('NumeroDidentificationFiscale__c'));
        if (hasVal(data, 'NumeroDidentificationTaxePro__c')) arf.put('NumeroDidentificationTaxePro__c', (String)data.get('NumeroDidentificationTaxePro__c'));
        if (hasVal(data, 'NumeroAttestation__c')) arf.put('NumeroAttestation__c', (String)data.get('NumeroAttestation__c'));

        // Dates
        if (hasVal(data, 'DateEdition__c')) {
            Date d = Date.valueOf((String)data.get('DateEdition__c'));
            arf.put('DateEdition__c', d);
            arf.put('DateDebut__c', d); // Synchro
        }
        if (hasVal(data, 'DateReceptionDemande__c')) arf.put('DateReceptionDemande__c', Date.valueOf((String)data.get('DateReceptionDemande__c')));

        // Booléens
        if (data.containsKey('EstEnRegularite__c')) arf.put('EstEnRegularite__c', (Boolean)data.get('EstEnRegularite__c'));
        if (data.containsKey('NestPasEnRegle__c')) arf.put('NestPasEnRegle__c', (Boolean)data.get('NestPasEnRegle__c'));
        if (data.containsKey('AConstiteDesGarantiesSuffisante__c')) arf.put('AConstiteDesGarantiesSuffisante__c', (Boolean)data.get('AConstiteDesGarantiesSuffisante__c'));

        update arf;
    }

    // --- Helper OCR (Identique à ARFScannerService) ---
    private static String getRawTextFromOCR(String base64Data) {
        String apiKey = System.Label.OCR_Space_Key;
        if (String.isBlank(apiKey)) throw new CalloutException('Clé API OCR manquante.');

        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://api.ocr.space/parse/image');
        req.setMethod('POST');
        req.setHeader('apikey', apiKey);
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        // Configuration optimisée pour documents structurés
        req.setBody('language=fre&isOverlayRequired=false&OCREngine=2&scale=true&detectOrientation=true&isTable=true&base64Image=data:application/pdf;base64,' + EncodingUtil.urlEncode(base64Data, 'UTF-8'));
        req.setTimeout(120000);

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            Map<String, Object> r = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            List<Object> pr = (List<Object>) r.get('ParsedResults');
            if (pr != null && !pr.isEmpty()) {
                String text = (String) ((Map<String, Object>) pr[0]).get('ParsedText');
                // Nettoyage basique avant envoi à l'IA
                return text.replaceAll('[^\\x00-\\x7F]', ' ').replaceAll('\\s+', ' ').trim();
            }
        }
        return '';
    }

    private static Boolean hasVal(Map<String, Object> data, String key) {
        return data.containsKey(key) && String.isNotBlank((String)data.get(key));
    }
}