public with sharing class SoumissionSummaryController {

    public class ItemSummary {
        @AuraEnabled public String name;
        @AuraEnabled public String folder;
        @AuraEnabled public String inputType;
        @AuraEnabled public String fileType;
        @AuraEnabled public Boolean isStandard;
        @AuraEnabled public Boolean provided;
        @AuraEnabled public String value;
        @AuraEnabled public Id documentId;
        @AuraEnabled public String title;
        @AuraEnabled public Id downloadVersionId;
        @AuraEnabled public Boolean fromResponse;
        @AuraEnabled public Id contentVersionId;
        @AuraEnabled public Integer contentSize;
        @AuraEnabled public String contentExtension;
        @AuraEnabled public String downloadUrl;
        @AuraEnabled public Boolean hasSubFields;
        @AuraEnabled public List<SubFieldAnswer> subFieldAnswers;
        @AuraEnabled public String comment;
        @AuraEnabled public Boolean isRequired;
    }

    // ── NOUVEAU ──
    public class SubFieldAnswer {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        @AuraEnabled public String fieldType;
    }

    public class SummaryDto {
        @AuraEnabled public Id soumissionId;
        @AuraEnabled public List<ItemSummary> items;
    }

    public class SupplierDto {
        @AuraEnabled public Id soumissionId;
        @AuraEnabled public Id accountId;
        @AuraEnabled public String accountName;
        @AuraEnabled public DateTime submissionDate;
        @AuraEnabled public String recordTypeName;
        @AuraEnabled public Boolean tousMembresDeverrouilles;
        @AuraEnabled public Boolean canViewTechnique;
        @AuraEnabled public Boolean canViewFinancier;
        @AuraEnabled public String decisionComite;
    }

    @AuraEnabled(cacheable=true)
    public static SummaryDto getSummary(Id appelOffresId, Id soumissionId) {
        SummaryDto dto = new SummaryDto();
        dto.items = new List<ItemSummary>();

        if (appelOffresId == null) {
            if (soumissionId != null) {
                try {
                    Soumission__c s0 = [SELECT Appel_Offres__c FROM Soumission__c WHERE Id = :soumissionId LIMIT 1];
                    if (s0 != null) appelOffresId = s0.Appel_Offres__c;
                } catch (Exception ex) {}
            }
        }
        if (appelOffresId == null) return dto;

        Appel_Offres__c ao = [SELECT Id, Files_to_Display__c FROM Appel_Offres__c WHERE Id = :appelOffresId LIMIT 1];

        // ── MODIFICATION 1 : gestion du nouveau format JSON {docs, sections} ──
        List<Object> configItems = new List<Object>();
        if (String.isNotBlank(ao.Files_to_Display__c)) {
            try {
                String raw = ao.Files_to_Display__c.trim();
                if (raw.startsWith('[')) {
                    // Ancien format : tableau plat
                    configItems = (List<Object>) JSON.deserializeUntyped(raw);
                } else {
                    // Nouveau format : { "docs": [...], "sections": {...} }
                    Map<String, Object> rootMap = (Map<String, Object>) JSON.deserializeUntyped(raw);
                    if (rootMap.containsKey('docs') && rootMap.get('docs') != null) {
                        configItems = (List<Object>) rootMap.get('docs');
                    }
                }
            } catch (Exception ex) { /* JSON invalide : liste vide */ }
        }
        // ── FIN MODIFICATION 1 ──

        Soumission__c s;
        if (soumissionId != null) {
            List<Soumission__c> lst = [SELECT Id, Reponse__c FROM Soumission__c WHERE Id = :soumissionId LIMIT 1];
            if (!lst.isEmpty()) s = lst[0];
        } else {
            List<Soumission__c> lst = [SELECT Id, Reponse__c FROM Soumission__c WHERE Appel_Offres__c = :appelOffresId ORDER BY CreatedDate DESC LIMIT 1];
            if (!lst.isEmpty()) s = lst[0];
        }
        dto.soumissionId = s != null ? s.Id : null;

        Map<String, Object> reponseMap = new Map<String, Object>();
        if (s != null && String.isNotBlank(s.Reponse__c)) {
            try {
                Object resp = JSON.deserializeUntyped(s.Reponse__c);
                if (resp instanceof Map<String, Object>) reponseMap = (Map<String, Object>) resp;
            } catch (Exception e) {}
        }

        /*Set<Id> responseDocIds = new Set<Id>();
        if (!reponseMap.isEmpty()) {
            for (String k : reponseMap.keySet()) {
                Object v = reponseMap.get(k);
                if (v == null) continue;
                if (v instanceof String) {
                    String vs = ((String) v).trim();
                    if (vs.startsWith('069')) { try { responseDocIds.add(Id.valueOf(vs)); } catch (Exception ex) {} }
                    if (vs.startsWith('068')) {
                        try {
                            ContentVersion cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :Id.valueOf(vs) LIMIT 1];
                            if (cv != null && cv.ContentDocumentId != null) responseDocIds.add(cv.ContentDocumentId);
                        } catch (Exception ex) {}
                    }
                }
                // Map (sous-champs) : pas de docId à extraire
            }
        }*/
        // APRÈS
Set<Id> responseDocIds = new Set<Id>();
if (!reponseMap.isEmpty()) {
    for (String k : reponseMap.keySet()) {
        Object v = reponseMap.get(k);
        if (v == null) continue;

        String vs = null;

        if (v instanceof String) {
            vs = ((String) v).trim();
        } else if (v instanceof Map<String, Object>) {
            // Nouveau format fichier : { fileId: '069...', comment: '...' }
            Map<String, Object> vMap = (Map<String, Object>) v;
            Object fid = vMap.get('fileId');
            Object val = vMap.get('value');
            if (fid instanceof String) vs = ((String) fid).trim();
            else if (val instanceof String) vs = ((String) val).trim();
        }

        if (vs == null) continue;

        if (vs.startsWith('069')) { try { responseDocIds.add(Id.valueOf(vs)); } catch (Exception ex) {} }
        if (vs.startsWith('068')) {
            try {
                ContentVersion cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :Id.valueOf(vs) LIMIT 1];
                if (cv != null && cv.ContentDocumentId != null) responseDocIds.add(cv.ContentDocumentId);
            } catch (Exception ex) {}
        }
    }
}

        Map<Id, ContentDocument> docs = new Map<Id, ContentDocument>();
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        if (s != null) {
            links = [SELECT ContentDocumentId, LinkedEntityId,
                            ContentDocument.Title, ContentDocument.FileType, ContentDocument.FileExtension,
                            ContentDocument.LatestPublishedVersionId
                     FROM ContentDocumentLink WHERE LinkedEntityId = :s.Id];
            for (ContentDocumentLink l : links) { if (l.ContentDocument != null) docs.put(l.ContentDocumentId, l.ContentDocument); }
        }
        if (!responseDocIds.isEmpty()) {
            for (ContentDocument cd : [SELECT Id, Title, FileExtension, LatestPublishedVersionId FROM ContentDocument WHERE Id IN :responseDocIds]) {
                if (cd != null) docs.put(cd.Id, cd);
            }
        }

        Map<Id, ContentVersion> latestVersionMap = new Map<Id, ContentVersion>();
        Map<Id, ContentVersion> cvById = new Map<Id, ContentVersion>();
        if (!docs.isEmpty()) {
            for (ContentVersion cv : [SELECT Id, ContentDocumentId, FileExtension, ContentSize FROM ContentVersion WHERE ContentDocumentId IN :docs.keySet() AND IsLatest = true]) {
                latestVersionMap.put(cv.ContentDocumentId, cv);
                cvById.put(cv.Id, cv);
            }
        }

        for (Object o : configItems) {
            if (!(o instanceof Map<String, Object>)) continue;
            Map<String, Object> m = (Map<String, Object>) o;
            ItemSummary it = new ItemSummary();
            it.name = (String) m.get('name');
            String configKey = null;
            if (m.containsKey('key'))        configKey = String.valueOf(m.get('key'));
            else if (m.containsKey('field')) configKey = String.valueOf(m.get('field'));
            if (configKey == null) configKey = it.name;
            it.folder     = (String)  m.get('folder');
            it.inputType  = (String)  m.get('inputType');
            it.fileType   = (String)  m.get('fileType');
            it.isStandard = (Boolean) m.get('isStandard');
            it.isRequired = m.containsKey('isRequired') ? (Boolean) m.get('isRequired') : true;
            it.provided   = false;
            it.hasSubFields    = false;
            it.subFieldAnswers = new List<SubFieldAnswer>();

           /* if (it.inputType != null && it.inputType.toLowerCase() == 'file') {
                // Logique fichier inchangée
                if (!reponseMap.isEmpty()) {
                    Object respVal = reponseMap.get(it.name);
                    if (respVal != null && respVal instanceof String) {
                        String rvs = ((String) respVal).trim();
                        if (rvs.startsWith('069')) {
                            try {
                                Id docId = Id.valueOf(rvs);
                                ContentDocument cd = docs.get(docId);
                                if (cd != null) {
                                    it.provided = true; it.documentId = cd.Id; it.title = cd.Title; it.fromResponse = true;
                                    ContentVersion cv = latestVersionMap.get(cd.Id);
                                    if (cv != null) {
                                        it.contentVersionId = cv.Id; it.contentSize = cv.ContentSize;
                                        it.contentExtension = cv.FileExtension; it.downloadVersionId = cv.Id;
                                        it.downloadUrl = '/sfc/servlet.shepherd/version/download/' + String.valueOf(cv.Id);
                                    } else {
                                        it.downloadVersionId = cd.LatestPublishedVersionId;
                                        it.downloadUrl = cd.LatestPublishedVersionId != null ? '/sfc/servlet.shepherd/version/download/' + String.valueOf(cd.LatestPublishedVersionId) : null;
                                    }
                                }
                            } catch (Exception ex) {}
                        } else if (rvs.startsWith('068')) {
                            try {
                                Id cvId = Id.valueOf(rvs);
                                ContentVersion respCv = cvById.get(cvId);
                                if (respCv == null) { try { respCv = [SELECT Id, ContentDocumentId, FileExtension, ContentSize FROM ContentVersion WHERE Id = :cvId LIMIT 1]; } catch (Exception qex) { respCv = null; } }
                                if (respCv != null && respCv.ContentDocumentId != null) {
                                    ContentDocument cd = docs.get(respCv.ContentDocumentId);
                                    if (cd == null) { try { cd = [SELECT Id, Title, FileExtension, LatestPublishedVersionId FROM ContentDocument WHERE Id = :respCv.ContentDocumentId LIMIT 1]; if (cd != null) docs.put(cd.Id, cd); } catch (Exception dex) { cd = null; } }
                                    if (cd != null) {
                                        it.provided = true; it.documentId = cd.Id; it.title = cd.Title; it.fromResponse = true;
                                        it.contentVersionId = respCv.Id; it.contentSize = respCv.ContentSize;
                                        it.contentExtension = respCv.FileExtension; it.downloadVersionId = respCv.Id;
                                        it.downloadUrl = '/sfc/servlet.shepherd/version/download/' + String.valueOf(respCv.Id);
                                    }
                                }
                            } catch (Exception ex) {}
                        }
                    }
                }
                if (!it.provided) {
                    ContentDocument found = null;
                    for (ContentDocumentLink l : links) {
                        ContentDocument cd = l.ContentDocument;
                        if (cd == null) continue;
                        if (cd.Title == it.name || (it.name != null && cd.Title != null && cd.Title.startsWith(it.name))) { found = cd; break; }
                    }
                    if (found != null) {
                        it.provided = true; it.documentId = found.Id; it.title = found.Title;
                        it.fromResponse = responseDocIds != null && responseDocIds.contains(found.Id);
                        ContentVersion cv = latestVersionMap.get(found.Id);
                        if (cv != null) {
                            it.contentVersionId = cv.Id; it.contentSize = cv.ContentSize;
                            it.contentExtension = cv.FileExtension; it.downloadVersionId = cv.Id;
                            it.downloadUrl = '/sfc/servlet.shepherd/version/download/' + String.valueOf(cv.Id);
                        } else {
                            it.downloadVersionId = found.LatestPublishedVersionId;
                            it.downloadUrl = found.LatestPublishedVersionId != null ? '/sfc/servlet.shepherd/version/download/' + String.valueOf(found.LatestPublishedVersionId) : null;
                        }
                    }
                }
            } */
           if (it.inputType != null && it.inputType.toLowerCase() == 'file') {
    if (!reponseMap.isEmpty()) {
        Object respVal = reponseMap.get(it.name);

        // Extraction du fileId et du commentaire (nouveau format { fileId, comment } ou ancien format string)
        String rvs = null;
        if (respVal instanceof Map<String, Object>) {
            Map<String, Object> respValMap = (Map<String, Object>) respVal;
            Object fid = respValMap.get('fileId');
            Object vc  = respValMap.get('value');
            Object cm  = respValMap.get('comment');
            if (fid instanceof String) rvs = ((String) fid).trim();
            else if (vc instanceof String) rvs = ((String) vc).trim();
            if (cm instanceof String && String.isNotBlank((String) cm)) {
                it.comment = (String) cm;
            }
        } else if (respVal instanceof String) {
            rvs = ((String) respVal).trim();
        }

        if (rvs != null && rvs.startsWith('069')) {
            try {
                Id docId = Id.valueOf(rvs);
                ContentDocument cd = docs.get(docId);
                if (cd != null) {
                    it.provided = true; it.documentId = cd.Id; it.title = cd.Title; it.fromResponse = true;
                    ContentVersion cv = latestVersionMap.get(cd.Id);
                    if (cv != null) {
                        it.contentVersionId = cv.Id; it.contentSize = cv.ContentSize;
                        it.contentExtension = cv.FileExtension; it.downloadVersionId = cv.Id;
                        it.downloadUrl = '/sfc/servlet.shepherd/version/download/' + String.valueOf(cv.Id);
                    } else {
                        it.downloadVersionId = cd.LatestPublishedVersionId;
                        it.downloadUrl = cd.LatestPublishedVersionId != null ? '/sfc/servlet.shepherd/version/download/' + String.valueOf(cd.LatestPublishedVersionId) : null;
                    }
                }
            } catch (Exception ex) {}
        } else if (rvs != null && rvs.startsWith('068')) {
            try {
                Id cvId = Id.valueOf(rvs);
                ContentVersion respCv = cvById.get(cvId);
                if (respCv == null) { try { respCv = [SELECT Id, ContentDocumentId, FileExtension, ContentSize FROM ContentVersion WHERE Id = :cvId LIMIT 1]; } catch (Exception qex) { respCv = null; } }
                if (respCv != null && respCv.ContentDocumentId != null) {
                    ContentDocument cd = docs.get(respCv.ContentDocumentId);
                    if (cd == null) { try { cd = [SELECT Id, Title, FileExtension, LatestPublishedVersionId FROM ContentDocument WHERE Id = :respCv.ContentDocumentId LIMIT 1]; if (cd != null) docs.put(cd.Id, cd); } catch (Exception dex) { cd = null; } }
                    if (cd != null) {
                        it.provided = true; it.documentId = cd.Id; it.title = cd.Title; it.fromResponse = true;
                        it.contentVersionId = respCv.Id; it.contentSize = respCv.ContentSize;
                        it.contentExtension = respCv.FileExtension; it.downloadVersionId = respCv.Id;
                        it.downloadUrl = '/sfc/servlet.shepherd/version/download/' + String.valueOf(respCv.Id);
                    }
                }
            } catch (Exception ex) {}
        }
    }
    if (!it.provided) {
        ContentDocument found = null;
        for (ContentDocumentLink l : links) {
            ContentDocument cd = l.ContentDocument;
            if (cd == null) continue;
            if (cd.Title == it.name || (it.name != null && cd.Title != null && cd.Title.startsWith(it.name))) { found = cd; break; }
        }
        if (found != null) {
            it.provided = true; it.documentId = found.Id; it.title = found.Title;
            it.fromResponse = responseDocIds != null && responseDocIds.contains(found.Id);
            ContentVersion cv = latestVersionMap.get(found.Id);
            if (cv != null) {
                it.contentVersionId = cv.Id; it.contentSize = cv.ContentSize;
                it.contentExtension = cv.FileExtension; it.downloadVersionId = cv.Id;
                it.downloadUrl = '/sfc/servlet.shepherd/version/download/' + String.valueOf(cv.Id);
            } else {
                it.downloadVersionId = found.LatestPublishedVersionId;
                it.downloadUrl = found.LatestPublishedVersionId != null ? '/sfc/servlet.shepherd/version/download/' + String.valueOf(found.LatestPublishedVersionId) : null;
            }
        }
    } }
            else {
                // ── MODIFICATION 2 : String/Checkbox + support sous-champs ──
                if (!reponseMap.isEmpty()) {
                    Object rawVal = null;
                    if (reponseMap.containsKey(it.name)) rawVal = reponseMap.get(it.name);
                    if (rawVal == null && configKey != null && reponseMap.containsKey(configKey)) rawVal = reponseMap.get(configKey);
                    if (rawVal == null) {
                        String target = normalizeKey(it.name);
                        String target2 = configKey != null ? normalizeKey(configKey) : target;
                        for (String k : reponseMap.keySet()) {
                            String kn = normalizeKey(k);
                            if (kn == target || kn.contains(target) || target.contains(kn) || kn == target2) { rawVal = reponseMap.get(k); break; }
                        }
                    }
                    if (rawVal == null) {
                        List<String> tTokens = tokenize(it.name);
                        if (configKey != null) tTokens.addAll(tokenize(configKey));
                        Integer bestScore = 0; String bestKey = null;
                        for (String k : reponseMap.keySet()) {
                            List<String> rk = tokenize(k); Integer score = 0;
                            for (String tok : tTokens) if (rk.contains(tok)) score++;
                            if (score > bestScore) { bestScore = score; bestKey = k; }
                        }
                        if (bestScore > 0 && bestKey != null) rawVal = reponseMap.get(bestKey);
                    }

                    if (rawVal != null) {
                        // CAS 1 — valeur simple (String, Boolean)
                        if (rawVal instanceof String || rawVal instanceof Boolean) {
                            it.value       = String.valueOf(rawVal);
                            it.provided    = String.isNotBlank(it.value);
                            it.hasSubFields = false;
                        }
                        // CAS 2 — valeur structurée { subValues: { sfId: val } }
                        else if (rawVal instanceof Map<String, Object>) {
                            Map<String, Object> valMap = (Map<String, Object>) rawVal;
                            // Extraire le commentaire dans tous les cas
                                Object cm = valMap.get('comment');
                                if (cm instanceof String && String.isNotBlank((String) cm)) {
                                    it.comment = (String) cm;
                                }

                            Object subValuesRaw = valMap.get('subValues');
                            Object simpleVal    = valMap.get('value');

                            if (subValuesRaw instanceof Map<String, Object>) {
                                Map<String, Object> subValues = (Map<String, Object>) subValuesRaw;
                                List<Object> subFieldsDefs = new List<Object>();
                                if (m.get('subFields') instanceof List<Object>) subFieldsDefs = (List<Object>) m.get('subFields');
                                List<SubFieldAnswer> answers = new List<SubFieldAnswer>();
                                List<String> parts = new List<String>();
                                for (Object sfDefRaw : subFieldsDefs) {
                                    if (!(sfDefRaw instanceof Map<String, Object>)) continue;
                                    Map<String, Object> sfDef = (Map<String, Object>) sfDefRaw;
                                    String sfId    = (String) sfDef.get('id');
                                    String sfLabel = (String) sfDef.get('label');
                                    String sfType  = (String) sfDef.get('fieldType');
                                    Object sfVal   = subValues.get(sfId);
                                    if (sfVal != null) {
                                        SubFieldAnswer sfa = new SubFieldAnswer();
                                        sfa.label     = sfLabel;
                                        sfa.fieldType = sfType;
                                        sfa.value     = formatSubFieldValue(sfVal, sfType);
                                        answers.add(sfa);
                                        parts.add(sfLabel + ' : ' + sfa.value);
                                        it.provided = true;
                                    }
                                }
                                it.subFieldAnswers = answers;
                                it.hasSubFields    = !answers.isEmpty();
                                it.value = String.join(parts, ' | ');
                            }
                            else if (simpleVal instanceof String || simpleVal instanceof Boolean) {
                                // CAS 2b — { value: '...', comment: '...' } ou { value: true, comment: '...' }
                                // Couvre checkbox avec commentaire ET string simple avec commentaire
                                it.value        = String.valueOf(simpleVal);
                                it.provided     = String.isNotBlank(it.value) || simpleVal instanceof Boolean;
                                it.hasSubFields = false;
                            }
                                                
                        }
                    }
                }
               
            }
            dto.items.add(it);
        }
        return dto;
    }

    private static String formatSubFieldValue(Object val, String fieldType) {
        if (val == null) return '';
        String raw = String.valueOf(val);
        if ('boolean'.equals(fieldType)) return ('true'.equalsIgnoreCase(raw)) ? 'Oui' : 'Non';
        if ('currency'.equals(fieldType)) {
            try { return String.valueOf(Decimal.valueOf(raw.replace(',', '.')).setScale(2)) + ' MAD'; } catch (Exception e) { return raw; }
        }
        if ('percent'.equals(fieldType)) return raw + ' %';
        return raw;
    }

    @AuraEnabled(cacheable=true)
    public static Id resolveAppelOffresId(Id recordId) {
        if (recordId == null) return null;
        try { Commission_Ouverture__c c = [SELECT Appel_Offres__c FROM Commission_Ouverture__c WHERE Id = :recordId LIMIT 1]; return c.Appel_Offres__c; }
        catch (Exception e) { return null; }
    }

    private static String normalizeKey(String s) {
        if (s == null) return '';
        try { return s.replaceAll('[^0-9a-zA-Z]', '').toLowerCase(); } catch (Exception e) { return s.toLowerCase(); }
    }

    private static List<String> tokenize(String s) {
        List<String> out = new List<String>();
        if (s == null) return out;
        try { for (String part : s.split('[^0-9a-zA-Z]+')) { if (String.isBlank(part)) continue; out.add(part.toLowerCase()); } }
        catch (Exception e) { out.add(s.toLowerCase()); }
        return out;
    }

    public class DossierAccessDto {
        @AuraEnabled public Boolean canViewTechnique;
        @AuraEnabled public Boolean canViewFinancier;
    }

    @AuraEnabled(cacheable=true)
    public static DossierAccessDto getDossierAccess(Id soumissionId) {
        DossierAccessDto out = new DossierAccessDto();
        out.canViewTechnique = false; out.canViewFinancier = false;
        if (soumissionId == null) return out;
        try {
            Soumission__c s = [SELECT Id, Appel_Offres__c FROM Soumission__c WHERE Id = :soumissionId LIMIT 1];
            if (s == null) return out;
            Id aoId = s.Appel_Offres__c; if (aoId == null) return out;
            if (Schema.getGlobalDescribe().containsKey('Commission_Ouverture__c')) {
                List<Commission_Ouverture__c> comms = [SELECT Id, RecordTypeId FROM Commission_Ouverture__c WHERE Appel_Offres__c = :aoId];
                Set<Id> rtIds = new Set<Id>();
                for (Commission_Ouverture__c c : comms) if (c.RecordTypeId != null) rtIds.add(c.RecordTypeId);
                Map<Id,String> rtNames = new Map<Id,String>();
                if (!rtIds.isEmpty()) for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE Id IN :rtIds]) rtNames.put(rt.Id, rt.Name);
                for (Commission_Ouverture__c cs : comms) {
                    String lower = rtNames.containsKey(cs.RecordTypeId) ? rtNames.get(cs.RecordTypeId).toLowerCase() : '';
                    Boolean isOuverture = lower.contains('ouverture');
                    Boolean isTech = lower.contains('tech') || lower.contains('technique');
                    Boolean isFin  = lower.contains('fin')  || lower.contains('finance') || lower.contains('financier');
                    if (isOuverture && isTech) out.canViewTechnique = true;
                    if (isOuverture && isFin)  out.canViewFinancier = true;
                    if (!isOuverture) {
                        Boolean isComite = lower.contains('comit') || lower.contains('commission');
                        if (isComite && isTech) out.canViewTechnique = true;
                        if (isComite && isFin)  out.canViewFinancier = true;
                    }
                }
            }
        } catch (Exception e) {}
        return out;
    }

    @AuraEnabled
    public static List<SupplierDto> getSuppliers(Id appelOffresId) {
        List<SupplierDto> out = new List<SupplierDto>();
        if (appelOffresId == null) return out;
        Map<String, Schema.SObjectField> fieldsMap = Schema.SObjectType.Soumission__c.fields.getMap();
        Boolean hasTous = fieldsMap.containsKey('Tous_Membres_Deverrouilles__c');
        Boolean hasRecordType = fieldsMap.containsKey('RecordTypeId');
        Boolean hasDecisionComite = fieldsMap.containsKey('Decision_comite__c');
        String soql = 'SELECT Id, Compte_Fournisseur__c, Compte_Fournisseur__r.Name, CreatedDate';
        if (hasRecordType) soql += ', RecordTypeId';
        if (hasTous)       soql += ', Tous_Membres_Deverrouilles__c';
        if (hasDecisionComite) soql += ', Decision_comite__c';
        String whereClause = ' WHERE Appel_Offres__c = :appelOffresId';
        if (fieldsMap.containsKey('Statut__c')) whereClause += ' AND Statut__c = \'Soumis\'';
        soql += ' FROM Soumission__c' + whereClause + ' ORDER BY Compte_Fournisseur__r.Name ASC, CreatedDate DESC';
        List<Soumission__c> soumList = Database.query(soql);
        Set<Id> rtIds = new Set<Id>();
        if (hasRecordType) for (Soumission__c s : soumList) { Object rid = s.get('RecordTypeId'); if (rid != null) rtIds.add((Id) rid); }
        Map<Id, String> rtNameMap = new Map<Id, String>();
        if (!rtIds.isEmpty()) for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE Id IN :rtIds]) rtNameMap.put(rt.Id, rt.Name);
        Boolean commissionTechniqueOpened = false; Boolean commissionFinancierOpened = false;
        try {
            Map<String, Schema.SObjectType> g = Schema.getGlobalDescribe();
            if (g.containsKey('Commission_Ouverture__c')) {
                Schema.DescribeSObjectResult cd = g.get('Commission_Ouverture__c').getDescribe();
                Map<String, Schema.SObjectField> commFields = cd.fields.getMap();
                Boolean commHasTous = commFields.containsKey('Tous_Membres_Deverrouilles__c');
                Boolean commHasRT   = commFields.containsKey('RecordTypeId');
                String commSoql = 'SELECT Id';
                if (commHasRT)   commSoql += ', RecordTypeId';
                if (commHasTous) commSoql += ', Tous_Membres_Deverrouilles__c';
                commSoql += ' FROM Commission_Ouverture__c WHERE Appel_Offres__c = :appelOffresId';
                List<SObject> comms = Database.query(commSoql);
                Set<Id> commRtIds = new Set<Id>();
                for (SObject cs : comms) { if (commHasRT) { Object rid = cs.get('RecordTypeId'); if (rid != null) commRtIds.add((Id)rid); } }
                Map<Id, String> commRtNames = new Map<Id, String>();
                if (!commRtIds.isEmpty()) for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE Id IN :commRtIds]) commRtNames.put(rt.Id, rt.Name);
                for (SObject cs : comms) {
                    Boolean tous = false;
                    if (commHasTous) { try { tous = (Boolean) cs.get('Tous_Membres_Deverrouilles__c'); } catch (Exception ex) { tous = false; } }
                    String rtName = null;
                    if (commHasRT) { Object rid = cs.get('RecordTypeId'); if (rid != null && commRtNames.containsKey((Id)rid)) rtName = commRtNames.get((Id)rid); }
                    String lower = rtName != null ? rtName.toLowerCase() : '';
                    Boolean isOuverture = lower.contains('ouverture');
                    Boolean isTech = lower.contains('tech') || lower.contains('technique');
                    Boolean isFin  = lower.contains('fin')  || lower.contains('finance') || lower.contains('financier');
                    if (tous && isOuverture && isTech) commissionTechniqueOpened = true;
                    if (tous && isOuverture && isFin)  commissionFinancierOpened = true;
                    if (tous && !isOuverture) {
                        Boolean isComite = lower.contains('comit') || lower.contains('commission');
                        if (isComite && isTech) commissionTechniqueOpened = true;
                        if (isComite && isFin)  commissionFinancierOpened = true;
                    }
                }
            }
        } catch (Exception e) {}
        for (Soumission__c s : soumList) {
            SupplierDto d = new SupplierDto();
            d.soumissionId = s.Id; d.accountId = s.Compte_Fournisseur__c;
            d.accountName  = s.Compte_Fournisseur__r != null ? s.Compte_Fournisseur__r.Name : null;
            d.submissionDate = s.CreatedDate;
            if (hasTous) { try { d.tousMembresDeverrouilles = (Boolean) s.get('Tous_Membres_Deverrouilles__c'); } catch (Exception ex) { d.tousMembresDeverrouilles = false; } }
            else d.tousMembresDeverrouilles = false;
            if (hasRecordType) { Object rid = s.get('RecordTypeId'); d.recordTypeName = (rid != null && rtNameMap.containsKey((Id)rid)) ? rtNameMap.get((Id)rid) : null; }
            else d.recordTypeName = null;
            Integer stageIdx = -1;
            if (d.recordTypeName != null) {
                String rn = d.recordTypeName.toLowerCase();
                List<String> order = new List<String>{'ouverture des plis techniques','dépouillement tech','ouverture financière','ouverture des plis financiers','dépouillement fin','adjudication','termin'};
                for (Integer i = 0; i < order.size(); i++) if (rn.contains(order[i])) { stageIdx = i; break; }
            }
            d.canViewTechnique = commissionTechniqueOpened || (d.tousMembresDeverrouilles && stageIdx >= 0);
            d.canViewFinancier = commissionFinancierOpened || (d.tousMembresDeverrouilles && stageIdx >= 2);
            d.decisionComite = hasDecisionComite ? (String) s.get('Decision_comite__c') : null;
            out.add(d);
        }
        return out;
    }

    @AuraEnabled
    public static String updateCommitteeDecision(Id soumissionId, String decision) {
        if (soumissionId == null) {
            throw new AuraHandledException('Soumission invalide.');
        }

        Set<String> allowed = new Set<String>{'Qualifié', 'Eliminé'};
        if (String.isBlank(decision) || !allowed.contains(decision)) {
            throw new AuraHandledException('Décision invalide.');
        }

        Map<String, Schema.SObjectField> fieldsMap = Schema.SObjectType.Soumission__c.fields.getMap();
        if (!fieldsMap.containsKey('Decision_comite__c')) {
            throw new AuraHandledException('Le champ Decision_comite__c est introuvable sur Soumission__c.');
        }

        Soumission__c s = [SELECT Id FROM Soumission__c WHERE Id = :soumissionId LIMIT 1];
        s.put('Decision_comite__c', decision);
        update s;
        return decision;
    }
}