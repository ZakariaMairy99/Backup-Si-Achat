public with sharing class CompanyInfoSearchService {

    @AuraEnabled
    public static Map<String, String> searchCompanyData(Id accountId) {
        try {
            Account acc = [
                SELECT Id, Name, DBA__c, AI_LastSearchDate__c, AI_Score__c, AI_Resume__c,
                    AI_Secteur__c, AI_DateCreation__c, AI_Capital__c, AI_Siege__c,
                    AI_Employes__c, AI_Ville__c, AI_DataQuality__c, AI_IsValid__c
                FROM Account WHERE Id = :accountId LIMIT 1
            ];
            String companyName = String.isNotBlank(acc.DBA__c) ? acc.DBA__c : acc.Name;
            
            if (String.isBlank(companyName)) {
                throw new AuraHandledException('Le nom du compte est vide.');
            }

            DateTime now = DateTime.now();
            if (acc.AI_LastSearchDate__c != null) {
                Long diffMillis = now.getTime() - acc.AI_LastSearchDate__c.getTime();
                if (diffMillis < 604800000) {
                    Map<String, String> cachedResult = buildResultFromAccount(acc);
                    cachedResult.put('FromCache', 'true');
                    return cachedResult;
                }
            }

            // Step 1 : DuckDuckGo
            Map<String, String> result = fetchFromDuckDuckGo(companyName);

            // Step 2 : Wikipedia if needed
            if (!isValidCompanyResult(result)) {
                result = fetchFromWikipedia(companyName, result);
            }

            // Step 3 : Wikidata if still needed
            if (!isValidCompanyResult(result)) {
                result = fetchFromWikidata(companyName, result);
            }

            // Final validation
            if (isValidCompanyResult(result)) {
                result.put('IsValid', 'true');
            } else {
                result.put('IsValid', 'false');
            }

            result.put('AI_LastSearchDate__c', String.valueOf(DateTime.now()));
            saveToAccount(accountId, result);

            result.put('FromCache', 'false');
            return result;

        } catch (AuraHandledException auraEx) {
            throw auraEx;
        } catch (Exception e) {
            System.debug('CRITICAL ERROR: ' + e.getMessage() + '\n' + e.getStackTraceString());
            AuraHandledException auraEx = new AuraHandledException(e.getMessage());
            auraEx.setMessage(e.getMessage());
            throw auraEx;
        }
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getExistingData(Id accountId) {
        Account acc = [
            SELECT Id, Name, DBA__c, AI_LastSearchDate__c, AI_Score__c,
                AI_Resume__c, AI_Secteur__c, AI_DateCreation__c,
                AI_Capital__c, AI_Siege__c, AI_Employes__c,
                AI_Ville__c, AI_DataQuality__c, AI_IsValid__c
            FROM Account WHERE Id = :accountId LIMIT 1
        ];

        if (acc.AI_LastSearchDate__c == null) {
            return null;
        }

        Map<String, String> result = new Map<String, String>();
        result.put('Resume', acc.AI_Resume__c != null ? acc.AI_Resume__c : 'Non renseigné');
        result.put('Secteur', acc.AI_Secteur__c != null ? acc.AI_Secteur__c : 'Non renseigné');
        result.put('DateCreation', acc.AI_DateCreation__c != null ? acc.AI_DateCreation__c : 'Non renseigné');
        result.put('Capital', acc.AI_Capital__c != null ? acc.AI_Capital__c : 'Non renseigné');
        result.put('Siege', acc.AI_Siege__c != null ? acc.AI_Siege__c : 'Non renseigné');
        result.put('Employes', acc.AI_Employes__c != null ? acc.AI_Employes__c : 'Non renseigné');
        result.put('Ville', acc.AI_Ville__c != null ? acc.AI_Ville__c : 'Non renseigné');
        result.put('DataQuality', acc.AI_DataQuality__c != null ? acc.AI_DataQuality__c : 'low');
        result.put('IsValid', acc.AI_IsValid__c == true ? 'true' : 'false');
        result.put('FromCache', 'true');
        result.put('AI_Score__c', acc.AI_Score__c != null ? String.valueOf(acc.AI_Score__c.intValue()) : '0');
        result.put('AI_LastSearchDate__c', acc.AI_LastSearchDate__c != null ? String.valueOf(acc.AI_LastSearchDate__c) : '');

        return result;
    }

    private static Map<String, String> buildResultFromAccount(Account acc) {
        Map<String, String> result = new Map<String, String>();
        result.put('Secteur', normalizeAccountValue(acc.AI_Secteur__c));
        result.put('DateCreation', normalizeAccountValue(acc.AI_DateCreation__c));
        result.put('Capital', normalizeAccountValue(acc.AI_Capital__c));
        result.put('Siege', normalizeAccountValue(acc.AI_Siege__c));
        result.put('Resume', normalizeAccountValue(acc.AI_Resume__c));
        result.put('Employes', normalizeAccountValue(acc.AI_Employes__c));
        result.put('Ville', normalizeAccountValue(acc.AI_Ville__c));
        result.put('DataQuality', String.isBlank(acc.AI_DataQuality__c) ? 'low' : acc.AI_DataQuality__c);
        result.put('IsValid', acc.AI_IsValid__c == true ? 'true' : 'false');
        result.put('AI_Score__c', acc.AI_Score__c != null ? String.valueOf(acc.AI_Score__c) : '0');
        if (acc.AI_LastSearchDate__c != null) {
            result.put('AI_LastSearchDate__c', String.valueOf(acc.AI_LastSearchDate__c));
        }

        return result;
    }

    private static String normalizeAccountValue(String value) {
        return String.isBlank(value) ? 'Non renseigné' : value;
    }

    private static Map<String, String> fetchFromDuckDuckGo(String companyName) {
        String encodedCompanyName = EncodingUtil.urlEncode(companyName, 'UTF-8');
        String endpoint = 'https://api.duckduckgo.com/?q=' + encodedCompanyName + '&format=json&no_redirect=1&no_html=1&skip_disambig=1&kl=wt-wt';

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('GET');
        req.setTimeout(60000);

        Http http = new Http();
        HttpResponse res;
        Integer attempts = 0;
        while (attempts < 2) {
            res = http.send(req);
            if (res.getStatusCode() != 200) {
                throw new AuraHandledException('Erreur lors de l\'appel à DuckDuckGo (' + res.getStatusCode() + ')');
            }
            if (!String.isBlank(res.getBody())) {
                break;
            }
            attempts++;
            System.debug('DuckDuckGo empty body, attempt: ' + attempts);
        }

        // Check for empty body
        if (res == null || String.isBlank(res.getBody())) {
            System.debug('DuckDuckGo returned empty body for: ' + companyName);
            Map<String, String> emptyResult = new Map<String, String>();
            emptyResult.put('Resume', 'Non renseigné');
            emptyResult.put('Secteur', 'Non renseigné');
            emptyResult.put('DateCreation', 'Non renseigné');
            emptyResult.put('Capital', 'Non renseigné');
            emptyResult.put('Siege', 'Non renseigné');
            emptyResult.put('Employes', 'Non renseigné');
            emptyResult.put('Ville', 'Non renseigné');
            emptyResult.put('DataQuality', 'low');
            emptyResult.put('IsValid', 'false');
            return emptyResult;
        }

        Map<String, String> result = new Map<String, String>();
        result.put('Secteur', 'Non renseigné');
        result.put('DateCreation', 'Non renseigné');
        result.put('Capital', 'Non renseigné');
        result.put('Siege', 'Non renseigné');
        result.put('Resume', 'Non renseigné');
        result.put('Employes', 'Non renseigné');
        result.put('Ville', 'Non renseigné');
        result.put('DataQuality', 'low');

        try {
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());

            // Extract Resume from AbstractText
            try {
                Object resumeObj = responseMap.get('AbstractText');
                if (resumeObj != null) {
                    String resume = (String) resumeObj;
                    if (String.isNotBlank(resume)) {
                        result.put('Resume', resume);
                    }
                }
            } catch (Exception resumeEx) {
                System.debug('Resume extraction error: ' + resumeEx.getMessage());
            }

            // Extract Secteur from RelatedTopics
            try {
                Object relatedTopicsObj = responseMap.get('RelatedTopics');
                if (relatedTopicsObj != null) {
                    List<Object> relatedTopics = (List<Object>) relatedTopicsObj;
                    if (relatedTopics.size() > 0) {
                        Object firstTopicObj = relatedTopics.get(0);
                        Map<String, Object> firstTopic = (Map<String, Object>) firstTopicObj;
                        Object textObj = firstTopic.get('Text');
                        if (textObj != null) {
                            String firstTopicText = (String) textObj;
                            if (String.isNotBlank(firstTopicText)) {
                                Integer dashIndex = firstTopicText.indexOf('--');
                                if (dashIndex > 0) {
                                    result.put('Secteur', firstTopicText.substring(0, dashIndex).trim());
                                } else {
                                    result.put('Secteur', firstTopicText);
                                }
                            }
                        }
                    }
                }
            } catch (Exception secteurEx) {
                System.debug('Secteur extraction error: ' + secteurEx.getMessage());
            }

            // Extract DateCreation, Capital, Siege from Infobox
            try {
                Object infoboxObj = responseMap.get('Infobox');
                if (infoboxObj != null) {
                    Map<String, Object> infobox = (Map<String, Object>) infoboxObj;
                    Object contentObj = infobox.get('content');
                    if (contentObj != null) {
                        List<Object> contentList = (List<Object>) contentObj;

                        for (Object item : contentList) {
                            try {
                                Map<String, Object> contentItem = (Map<String, Object>) item;
                                Object labelObj = contentItem.get('label');
                                Object valueObj = contentItem.get('value');

                                if (labelObj != null && valueObj != null) {
                                    String label = ((String) labelObj).toLowerCase();
                                    String value = (String) valueObj;

                                    if (String.isNotBlank(value)) {
                                        // Extract DateCreation
                                        if (result.get('DateCreation').equals('Non renseigné')) {
                                            if (label.contains('founded') || label.contains('création') || label.contains('fondée')) {
                                                result.put('DateCreation', value);
                                            }
                                        }

                                        // Extract Capital
                                        if (result.get('Capital').equals('Non renseigné')) {
                                            if (label.contains('capital') || label.contains('revenue') || label.contains('chiffre')) {
                                                result.put('Capital', value);
                                            }
                                        }

                                        // Extract Siege
                                        if (result.get('Siege').equals('Non renseigné')) {
                                            if (label.contains('headquarters') || label.contains('siège') || label.contains('head office')) {
                                                result.put('Siege', value);
                                            }
                                        }

                                        // Extract Employes
                                        if (result.get('Employes').equals('Non renseigné')) {
                                            if (label.contains('employees') || label.contains('effectif') || label.contains('workforce')) {
                                                result.put('Employes', value);
                                            }
                                        }

                                        // Extract Ville
                                        if (result.get('Ville').equals('Non renseigné')) {
                                            if (label.contains('location') || label.contains('ville')) {
                                                result.put('Ville', value);
                                            }
                                        }
                                    }
                                }
                            } catch (Exception itemEx) {
                                System.debug('Infobox item parsing error: ' + itemEx.getMessage());
                            }
                        }
                    }
                }
            } catch (Exception infoboxEx) {
                System.debug('Infobox extraction error: ' + infoboxEx.getMessage());
            }

            // Fallback extraction from Resume
            extractFromResume(result, result.get('Resume'));

            return result;
        } catch (Exception parseEx) {
            System.debug('JSON PARSE ERROR: ' + parseEx.getMessage() + '\nRaw Body: ' + res.getBody());
            throw new AuraHandledException('Erreur lors du traitement de la réponse de DuckDuckGo : ' + parseEx.getMessage());
        }
    }

    private static Map<String, String> fetchFromWikipedia(String companyName, Map<String, String> existingResult) {
        String encodedName = EncodingUtil.urlEncode(companyName, 'UTF-8');
        String baseUrl = 'https://fr.wikipedia.org';
        String pageTitle = null;
        String searchBody = null;

        try {
            HttpRequest req = new HttpRequest();
            req.setEndpoint(baseUrl + '/w/api.php?action=query&list=search&srsearch=' + encodedName + '&utf8=&format=json&srlimit=1');
            req.setMethod('GET');
            req.setTimeout(60000);
            Http http = new Http();
            HttpResponse res = http.send(req);
            if (String.isBlank(res.getBody())) {
                System.debug('Wikipedia returned empty body');
                return existingResult;
            }
            searchBody = res.getBody();
        } catch (Exception callEx) {
            System.debug('Wikipedia FR search error: ' + callEx.getMessage());
        }

        if (searchBody != null) {
            try {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(searchBody);
                Map<String, Object> query = (Map<String, Object>) responseMap.get('query');
                if (query != null) {
                    List<Object> search = (List<Object>) query.get('search');
                    if (search != null && !search.isEmpty()) {
                        Map<String, Object> first = (Map<String, Object>) search[0];
                        Object titleObj = first.get('title');
                        if (titleObj != null) {
                            pageTitle = (String) titleObj;
                        }
                    }
                }
            } catch (Exception parseEx) {
                System.debug('Wikipedia FR search parse error: ' + parseEx.getMessage());
            }
        }

        if (String.isBlank(pageTitle)) {
            baseUrl = 'https://en.wikipedia.org';
            searchBody = null;
            try {
                HttpRequest req = new HttpRequest();
                req.setEndpoint(baseUrl + '/w/api.php?action=query&list=search&srsearch=' + encodedName + '&utf8=&format=json&srlimit=1');
                req.setMethod('GET');
                req.setTimeout(60000);
                Http http = new Http();
                HttpResponse res = http.send(req);
                if (String.isBlank(res.getBody())) {
                    System.debug('Wikipedia returned empty body');
                    return existingResult;
                }
                searchBody = res.getBody();
            } catch (Exception callEx) {
                System.debug('Wikipedia EN search error: ' + callEx.getMessage());
            }

            if (searchBody != null) {
                try {
                    Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(searchBody);
                    Map<String, Object> query = (Map<String, Object>) responseMap.get('query');
                    if (query != null) {
                        List<Object> search = (List<Object>) query.get('search');
                        if (search != null && !search.isEmpty()) {
                            Map<String, Object> first = (Map<String, Object>) search[0];
                            Object titleObj = first.get('title');
                            if (titleObj != null) {
                                pageTitle = (String) titleObj;
                            }
                        }
                    }
                } catch (Exception parseEx) {
                    System.debug('Wikipedia EN search parse error: ' + parseEx.getMessage());
                }
            }
        }

        if (String.isBlank(pageTitle)) {
            return existingResult;
        }

        String extractBody = null;
        try {
            String encodedTitle = EncodingUtil.urlEncode(pageTitle, 'UTF-8');
            HttpRequest req = new HttpRequest();
            req.setEndpoint(baseUrl + '/w/api.php?action=query&prop=extracts&exintro=true&explaintext=true&titles=' + encodedTitle + '&format=json');
            req.setMethod('GET');
            req.setTimeout(60000);
            Http http = new Http();
            HttpResponse res = http.send(req);
            if (String.isBlank(res.getBody())) {
                System.debug('Wikipedia returned empty body');
                return existingResult;
            }
            extractBody = res.getBody();
        } catch (Exception callEx) {
            System.debug('Wikipedia extract error: ' + callEx.getMessage());
        }

        if (extractBody != null) {
            try {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(extractBody);
                Map<String, Object> query = (Map<String, Object>) responseMap.get('query');
                if (query != null) {
                    Map<String, Object> pages = (Map<String, Object>) query.get('pages');
                    if (pages != null && !pages.isEmpty()) {
                        String extract = null;
                        for (Object pageObj : pages.values()) {
                            Map<String, Object> pageMap = (Map<String, Object>) pageObj;
                            Object extractObj = pageMap.get('extract');
                            if (extractObj != null) {
                                extract = (String) extractObj;
                            }
                            break;
                        }
                        if (String.isNotBlank(extract) && extract.length() > 30) {
                            if (isMissingValue(existingResult.get('Resume'))) {
                                existingResult.put('Resume', extract);
                            }
                            extractFromResume(existingResult, extract);
                        }
                    }
                }
            } catch (Exception parseEx) {
                System.debug('Wikipedia extract parse error: ' + parseEx.getMessage());
            }
        }

        return existingResult;
    }

    private static Map<String, String> fetchFromWikidata(String companyName, Map<String, String> existingResult) {
        String encodedName = EncodingUtil.urlEncode(companyName, 'UTF-8');
        String searchBody = null;
        String entityId = null;

        try {
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://www.wikidata.org/w/api.php?action=wbsearchentities&search=' + encodedName + '&language=fr&format=json&limit=1&type=item');
            req.setMethod('GET');
            req.setTimeout(60000);
            Http http = new Http();
            HttpResponse res = http.send(req);
            if (String.isBlank(res.getBody())) {
                System.debug('Wikidata returned empty body');
                return existingResult;
            }
            searchBody = res.getBody();
        } catch (Exception callEx) {
            System.debug('Wikidata search error: ' + callEx.getMessage());
        }

        if (searchBody != null) {
            try {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(searchBody);
                List<Object> search = (List<Object>) responseMap.get('search');
                if (search != null && !search.isEmpty()) {
                    Map<String, Object> first = (Map<String, Object>) search[0];
                    Object idObj = first.get('id');
                    if (idObj != null) {
                        entityId = (String) idObj;
                    }
                }
            } catch (Exception parseEx) {
                System.debug('Wikidata search parse error: ' + parseEx.getMessage());
            }
        }

        if (String.isBlank(entityId)) {
            return existingResult;
        }

        String entityBody = null;
        Map<String, Object> claims = null;
        try {
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://www.wikidata.org/wiki/Special:EntityData/' + entityId + '.json');
            req.setMethod('GET');
            req.setTimeout(60000);
            Http http = new Http();
            HttpResponse res = http.send(req);
            if (String.isBlank(res.getBody())) {
                System.debug('Wikidata returned empty body');
                return existingResult;
            }
            entityBody = res.getBody();
        } catch (Exception callEx) {
            System.debug('Wikidata entity error: ' + callEx.getMessage());
        }

        if (entityBody != null) {
            try {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(entityBody);
                Map<String, Object> entities = (Map<String, Object>) responseMap.get('entities');
                if (entities != null) {
                    Map<String, Object> entity = (Map<String, Object>) entities.get(entityId);
                    if (entity != null) {
                        claims = (Map<String, Object>) entity.get('claims');
                    }
                }
            } catch (Exception parseEx) {
                System.debug('Wikidata entity parse error: ' + parseEx.getMessage());
            }
        }

        if (claims == null) {
            return existingResult;
        }

        if (isMissingValue(existingResult.get('DateCreation'))) {
            try {
                List<Object> claimList = (List<Object>) claims.get('P571');
                if (claimList != null && !claimList.isEmpty()) {
                    Map<String, Object> claim = (Map<String, Object>) claimList[0];
                    Map<String, Object> mainsnak = (Map<String, Object>) claim.get('mainsnak');
                    Map<String, Object> datavalue = (Map<String, Object>) mainsnak.get('datavalue');
                    Map<String, Object> value = (Map<String, Object>) datavalue.get('value');
                    Object timeObj = value.get('time');
                    if (timeObj != null) {
                        String timeValue = (String) timeObj;
                        Matcher yearMatcher = Pattern.compile('(\\d{4})').matcher(timeValue);
                        if (yearMatcher.find()) {
                            existingResult.put('DateCreation', yearMatcher.group(1));
                        }
                    }
                }
            } catch (Exception ex) {
                System.debug('Wikidata P571 parse error: ' + ex.getMessage());
            }
        }

        if (isMissingValue(existingResult.get('Employes'))) {
            try {
                List<Object> claimList = (List<Object>) claims.get('P1128');
                if (claimList != null && !claimList.isEmpty()) {
                    Map<String, Object> claim = (Map<String, Object>) claimList[0];
                    Map<String, Object> mainsnak = (Map<String, Object>) claim.get('mainsnak');
                    Map<String, Object> datavalue = (Map<String, Object>) mainsnak.get('datavalue');
                    Map<String, Object> value = (Map<String, Object>) datavalue.get('value');
                    Object amountObj = value.get('amount');
                    if (amountObj != null) {
                        String amountValue = String.valueOf(amountObj);
                        Matcher numberMatcher = Pattern.compile('(\\d[\\d\\s,.]*)').matcher(amountValue);
                        if (numberMatcher.find()) {
                            existingResult.put('Employes', cleanExtractedValue(numberMatcher.group(1)));
                        }
                    }
                }
            } catch (Exception ex) {
                System.debug('Wikidata P1128 parse error: ' + ex.getMessage());
            }
        }

        if (isMissingValue(existingResult.get('Capital'))) {
            try {
                List<Object> claimList = (List<Object>) claims.get('P2139');
                if (claimList != null && !claimList.isEmpty()) {
                    Map<String, Object> claim = (Map<String, Object>) claimList[0];
                    Map<String, Object> mainsnak = (Map<String, Object>) claim.get('mainsnak');
                    Map<String, Object> datavalue = (Map<String, Object>) mainsnak.get('datavalue');
                    Map<String, Object> value = (Map<String, Object>) datavalue.get('value');
                    Object amountObj = value.get('amount');
                    if (amountObj != null) {
                        String amountValue = String.valueOf(amountObj);
                        Matcher numberMatcher = Pattern.compile('(\\d[\\d\\s,.]*)').matcher(amountValue);
                        if (numberMatcher.find()) {
                            existingResult.put('Capital', cleanExtractedValue(numberMatcher.group(1)));
                        }
                    }
                }
            } catch (Exception ex) {
                System.debug('Wikidata P2139 parse error: ' + ex.getMessage());
            }
        }

        if (isMissingValue(existingResult.get('Siege')) || isMissingValue(existingResult.get('Ville'))) {
            try {
                List<Object> claimList = (List<Object>) claims.get('P159');
                if (claimList != null && !claimList.isEmpty()) {
                    Map<String, Object> claim = (Map<String, Object>) claimList[0];
                    Map<String, Object> mainsnak = (Map<String, Object>) claim.get('mainsnak');
                    Map<String, Object> datavalue = (Map<String, Object>) mainsnak.get('datavalue');
                    Map<String, Object> value = (Map<String, Object>) datavalue.get('value');
                    String linkedId = (String) value.get('id');
                    if (String.isBlank(linkedId)) {
                        Object numericId = value.get('numeric-id');
                        if (numericId != null) {
                            linkedId = 'Q' + String.valueOf(numericId);
                        }
                    }
                    if (String.isNotBlank(linkedId)) {
                        String labelBody = null;
                        try {
                            HttpRequest req = new HttpRequest();
                            req.setEndpoint('https://www.wikidata.org/wiki/Special:EntityData/' + linkedId + '.json');
                            req.setMethod('GET');
                            req.setTimeout(60000);
                            Http http = new Http();
                            HttpResponse res = http.send(req);
                            if (String.isBlank(res.getBody())) {
                                System.debug('Wikidata returned empty body');
                                return existingResult;
                            }
                            labelBody = res.getBody();
                        } catch (Exception callEx) {
                            System.debug('Wikidata P159 label error: ' + callEx.getMessage());
                        }

                        if (labelBody != null) {
                            try {
                                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(labelBody);
                                Map<String, Object> entities = (Map<String, Object>) responseMap.get('entities');
                                if (entities != null) {
                                    Map<String, Object> entity = (Map<String, Object>) entities.get(linkedId);
                                    if (entity != null) {
                                        Map<String, Object> labels = (Map<String, Object>) entity.get('labels');
                                        String labelValue = null;
                                        if (labels != null) {
                                            Map<String, Object> frLabel = (Map<String, Object>) labels.get('fr');
                                            if (frLabel != null) {
                                                labelValue = (String) frLabel.get('value');
                                            }
                                            if (String.isBlank(labelValue)) {
                                                Map<String, Object> enLabel = (Map<String, Object>) labels.get('en');
                                                if (enLabel != null) {
                                                    labelValue = (String) enLabel.get('value');
                                                }
                                            }
                                        }
                                        if (String.isNotBlank(labelValue)) {
                                            if (isMissingValue(existingResult.get('Siege'))) {
                                                existingResult.put('Siege', labelValue);
                                            }
                                            if (isMissingValue(existingResult.get('Ville'))) {
                                                existingResult.put('Ville', labelValue);
                                            }
                                        }
                                    }
                                }
                            } catch (Exception parseEx) {
                                System.debug('Wikidata P159 label parse error: ' + parseEx.getMessage());
                            }
                        }
                    }
                }
            } catch (Exception ex) {
                System.debug('Wikidata P159 parse error: ' + ex.getMessage());
            }
        }

        if (isMissingValue(existingResult.get('Secteur'))) {
            try {
                List<Object> claimList = (List<Object>) claims.get('P452');
                if (claimList != null && !claimList.isEmpty()) {
                    Map<String, Object> claim = (Map<String, Object>) claimList[0];
                    Map<String, Object> mainsnak = (Map<String, Object>) claim.get('mainsnak');
                    Map<String, Object> datavalue = (Map<String, Object>) mainsnak.get('datavalue');
                    Map<String, Object> value = (Map<String, Object>) datavalue.get('value');
                    String linkedId = (String) value.get('id');
                    if (String.isBlank(linkedId)) {
                        Object numericId = value.get('numeric-id');
                        if (numericId != null) {
                            linkedId = 'Q' + String.valueOf(numericId);
                        }
                    }
                    if (String.isNotBlank(linkedId)) {
                        String labelBody = null;
                        try {
                            HttpRequest req = new HttpRequest();
                            req.setEndpoint('https://www.wikidata.org/wiki/Special:EntityData/' + linkedId + '.json');
                            req.setMethod('GET');
                            req.setTimeout(60000);
                            Http http = new Http();
                            HttpResponse res = http.send(req);
                            if (String.isBlank(res.getBody())) {
                                System.debug('Wikidata returned empty body');
                                return existingResult;
                            }
                            labelBody = res.getBody();
                        } catch (Exception callEx) {
                            System.debug('Wikidata P452 label error: ' + callEx.getMessage());
                        }

                        if (labelBody != null) {
                            try {
                                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(labelBody);
                                Map<String, Object> entities = (Map<String, Object>) responseMap.get('entities');
                                if (entities != null) {
                                    Map<String, Object> entity = (Map<String, Object>) entities.get(linkedId);
                                    if (entity != null) {
                                        Map<String, Object> labels = (Map<String, Object>) entity.get('labels');
                                        String labelValue = null;
                                        if (labels != null) {
                                            Map<String, Object> frLabel = (Map<String, Object>) labels.get('fr');
                                            if (frLabel != null) {
                                                labelValue = (String) frLabel.get('value');
                                            }
                                            if (String.isBlank(labelValue)) {
                                                Map<String, Object> enLabel = (Map<String, Object>) labels.get('en');
                                                if (enLabel != null) {
                                                    labelValue = (String) enLabel.get('value');
                                                }
                                            }
                                        }
                                        if (String.isNotBlank(labelValue)) {
                                            existingResult.put('Secteur', labelValue);
                                        }
                                    }
                                }
                            } catch (Exception parseEx) {
                                System.debug('Wikidata P452 label parse error: ' + parseEx.getMessage());
                            }
                        }
                    }
                }
            } catch (Exception ex) {
                System.debug('Wikidata P452 parse error: ' + ex.getMessage());
            }
        }

        return existingResult;
    }

    private static void saveToAccount(Id accountId, Map<String, String> result) {
        try {
            Account acc = new Account(Id = accountId);
            acc.AI_LastSearchDate__c = DateTime.now();
            acc.AI_DataQuality__c = result.get('DataQuality');
            acc.AI_Resume__c = result.get('Resume');
            acc.AI_Secteur__c = result.get('Secteur');
            acc.AI_DateCreation__c = result.get('DateCreation');
            acc.AI_Capital__c = result.get('Capital');
            acc.AI_Siege__c = result.get('Siege');
            acc.AI_Employes__c = result.get('Employes');
            acc.AI_Ville__c = result.get('Ville');
            acc.AI_IsValid__c = result.get('IsValid') == 'true';
            update acc;
        } catch (Exception e) {
            System.debug('SaveToAccount error: ' + e.getMessage());
        }
    }

    private static void extractFromResume(Map<String, String> result, String resume) {
        if (String.isBlank(resume) || resume == 'Non renseigné') {
            return;
        }

        if (isMissingValue(result.get('DateCreation'))) {
            try {
                Pattern datePattern = Pattern.compile('(?i)(fond[ée]+e?\\s+en|cr[ée]+e?\\s+en|established\\s+in|founded\\s+in)\\s+(\\d{4})');
                Matcher dateMatcher = datePattern.matcher(resume);
                if (dateMatcher.find()) {
                    String year = cleanExtractedValue(dateMatcher.group(2));
                    if (String.isNotBlank(year)) {
                        result.put('DateCreation', year);
                    }
                }
            } catch (Exception dateEx) {
                System.debug('Resume DateCreation extraction error: ' + dateEx.getMessage());
            }
        }

        if (isMissingValue(result.get('Capital'))) {
            try {
                Pattern capitalPattern = Pattern.compile('(?i)(capital(?:\\s+social)?(?:\\s+de)?|chiffre\\s+d.?affaires(?:\\s+de)?)\\s+([0-9][0-9.,]*\\s*(?:millions?|milliards?|billion|million|MAD|USD|EUR|DH|dollars?)?)');
                Matcher capitalMatcher = capitalPattern.matcher(resume);
                if (capitalMatcher.find()) {
                    String capital = cleanExtractedValue(capitalMatcher.group(2));
                    if (String.isNotBlank(capital)) {
                        result.put('Capital', capital);
                    }
                }
            } catch (Exception capitalEx) {
                System.debug('Resume Capital extraction error: ' + capitalEx.getMessage());
            }
        }

        if (isMissingValue(result.get('Employes'))) {
            try {
                Pattern employeesPattern = Pattern.compile('(?i)(\\d[\\d\\s,.]*)\\s*(?:employ[ée]s?|salari[ée]s?|employees?|collaborateurs?)');
                Matcher employeesMatcher = employeesPattern.matcher(resume);
                if (employeesMatcher.find()) {
                    String employees = cleanExtractedValue(employeesMatcher.group(1));
                    if (String.isNotBlank(employees)) {
                        result.put('Employes', employees);
                    }
                }
            } catch (Exception employeesEx) {
                System.debug('Resume Employes extraction error: ' + employeesEx.getMessage());
            }
        }

        if (isMissingValue(result.get('Employes'))) {
            try {
                Pattern employeesAltPattern = Pattern.compile('(?i)(?:emploie|compte|effectif\\s+de)\\s+(\\d[\\d\\s,.]*)');
                Matcher employeesAltMatcher = employeesAltPattern.matcher(resume);
                if (employeesAltMatcher.find()) {
                    String employeesAlt = cleanExtractedValue(employeesAltMatcher.group(1));
                    if (String.isNotBlank(employeesAlt)) {
                        result.put('Employes', employeesAlt);
                    }
                }
            } catch (Exception employeesAltEx) {
                System.debug('Resume Employes alt extraction error: ' + employeesAltEx.getMessage());
            }
        }

        if (isMissingValue(result.get('Siege')) || isMissingValue(result.get('Ville'))) {
            try {
                Pattern cityPattern = Pattern.compile('(?i)(?:si[èe]ge\\s+(?:social\\s+)?(?:est\\s+)?(?:situ[ée]\\s+)?[àa]|bas[ée]e?\\s+[àa]|headquartered\\s+in|situ[ée]\\s+[àa])\\s+([A-ZÀ-Ü][a-zà-ü]+(?:[\\s-][A-ZÀ-Ü][a-zà-ü]+)*)');
                Matcher cityMatcher = cityPattern.matcher(resume);
                if (cityMatcher.find()) {
                    String city = cleanExtractedValue(cityMatcher.group(1));
                    if (String.isNotBlank(city)) {
                        if (isMissingValue(result.get('Siege'))) {
                            result.put('Siege', city);
                        }
                        if (isMissingValue(result.get('Ville'))) {
                            result.put('Ville', city);
                        }
                    }
                }
            } catch (Exception cityEx) {
                System.debug('Resume Siege/Ville extraction error: ' + cityEx.getMessage());
            }
        }
    }

    private static String cleanExtractedValue(String value) {
        if (String.isBlank(value)) {
            return value;
        }

        String cleaned = value.trim();
        while (cleaned.length() > 0 && (cleaned.endsWith('.') || cleaned.endsWith(','))) {
            cleaned = cleaned.substring(0, cleaned.length() - 1).trim();
        }

        return cleaned;
    }

    private static Boolean isValidCompanyResult(Map<String, String> result) {
        String resume = result.get('Resume');
        Boolean hasResume = !isMissingValue(resume);
        Boolean resumeLongEnough = hasResume && resume.trim().length() >= 30;

        Integer filledFields = 0;
        if (hasValue(result.get('DateCreation'))) {
            filledFields++;
        }
        if (hasValue(result.get('Capital'))) {
            filledFields++;
        }
        if (hasValue(result.get('Employes'))) {
            filledFields++;
        }
        if (hasValue(result.get('Siege'))) {
            filledFields++;
        }
        if (hasValue(result.get('Secteur'))) {
            filledFields++;
        }

        String dataQuality;
        if (hasResume && filledFields >= 3) {
            dataQuality = 'high';
        } else if ((!hasResume || !resumeLongEnough) && filledFields < 2) {
            dataQuality = 'low';
        } else if (hasResume && filledFields >= 1) {
            dataQuality = 'medium';
        } else {
            dataQuality = 'medium';
        }

        result.put('DataQuality', dataQuality);

        return dataQuality != 'low';
    }

    private static Boolean isMissingValue(String value) {
        return String.isBlank(value) || value == 'Non renseigné';
    }

    private static Boolean hasValue(String value) {
        return !isMissingValue(value);
    }

    @AuraEnabled
    public static void saveScore(Id accountId, Integer score) {
        try {
            Account acc = new Account(Id = accountId, AI_Score__c = score);
            update acc;
        } catch (Exception e) {
            System.debug('Save score error: ' + e.getMessage());
        }
    }
}