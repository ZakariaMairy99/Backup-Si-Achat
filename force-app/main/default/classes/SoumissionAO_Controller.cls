public without sharing class SoumissionAO_Controller {

    @AuraEnabled(cacheable=false)
    public static AODetailsWrapper getAODetails(Id recordId) {
        if (recordId == null) return null;
        try {
            Id aoId = null;
            String existingResponses = '';
            Boolean submitted = false;
            
            String sObjName = recordId.getSObjectType().getDescribe().getName();
            
            if (sObjName.contains('Soumission__c')) {
                Soumission__c s = [SELECT Appel_Offres__c, Reponse__c, Statut__c FROM Soumission__c WHERE Id = :recordId LIMIT 1];
                aoId = s.Appel_Offres__c;
                existingResponses = s.Reponse__c;
                submitted = (s.Statut__c == 'Soumis');
            } else {
                aoId = recordId;
                Id currentSupplierId = getSupplierId();
                if (currentSupplierId != null) {
                    List<Soumission__c> existing = [SELECT Id, Reponse__c, Statut__c FROM Soumission__c 
                                                   WHERE Appel_Offres__c = :recordId 
                                                   AND Compte_Fournisseur__c = :currentSupplierId 
                                                   LIMIT 1];
                    if (!existing.isEmpty()) {
                        existingResponses = existing[0].Reponse__c;
                        submitted = (existing[0].Statut__c == 'Soumis');
                    }
                }
            }

            if (aoId == null) return null;

            Appel_Offres__c ao = [SELECT Name, Files_to_Display__c, Date_Limite_Reponse__c, Category__c
                                  FROM Appel_Offres__c WHERE Id = :aoId LIMIT 1];
            
            AODetailsWrapper wrapper = new AODetailsWrapper();
            wrapper.Name        = (ao.Name != null) ? ao.Name : 'Appel d\'Offres sans nom';
            wrapper.Config      = ao.Files_to_Display__c;
            wrapper.Responses   = existingResponses;
            wrapper.IsSubmitted = submitted;
            wrapper.Category    = ao.Category__c;
            wrapper.DateLimite  = ao.Date_Limite_Reponse__c;

            // ── MODIFICATION 1 : Structure hiérarchique dossiers/sections/params ──
            // Appel à getStructuredConfig pour que le LWC n'ait plus à parser le JSON brut.
            // Le LWC utilise désormais data.Structure au lieu de data.Config.
            try {
                wrapper.Structure = ConfigurationAO_Controller.getStructuredConfig(aoId);
            } catch (Exception ex) {
                // En cas d'erreur (config vide, format ancien…), on retourne une liste vide
                // pour que le LWC affiche simplement "aucun paramètre"
                wrapper.Structure = new List<Map<String, Object>>();
            }
            // ── FIN MODIFICATION 1 ──

            // Noms des fichiers déjà uploadés
            Map<String, String> fNamesMap = new Map<String, String>();
            if (String.isNotBlank(existingResponses)) {
                try {
                    Map<String, Object> respMap = (Map<String, Object>) JSON.deserializeUntyped(existingResponses);
                    Map<Id, String> idToKey = new Map<Id, String>();
                    for (String key : respMap.keySet()) {
                        Object val = respMap.get(key);
                        if (val instanceof String && ((String)val).startsWith('069')) {
                            idToKey.put((Id)val, key);
                        }
                    }
                    if (!idToKey.isEmpty()) {
                        for (ContentDocument cd : [SELECT Id, Title FROM ContentDocument WHERE Id IN :idToKey.keySet()]) {
                            fNamesMap.put(idToKey.get(cd.Id), cd.Title);
                        }
                    }
                } catch (Exception e) { /* Ignorer les erreurs JSON */ }
            }
            wrapper.FileNames = fNamesMap;

            // Nom du fournisseur pour renommage fichiers
            Id currentSupplierId = getSupplierId();
            if (currentSupplierId != null) {
                wrapper.SupplierName = [SELECT Name FROM Account WHERE Id = :currentSupplierId LIMIT 1].Name;
            } else {
                wrapper.SupplierName = UserInfo.getName();
            }

            // Statut exact de la soumission
            if (!sObjName.contains('Soumission__c') && aoId != null) {
                List<Soumission__c> sList = [SELECT Id, Statut__c FROM Soumission__c 
                                             WHERE Appel_Offres__c = :aoId 
                                             AND Compte_Fournisseur__c = :currentSupplierId LIMIT 1];
                wrapper.Status = sList.isEmpty() ? 'Nouveau' : sList[0].Statut__c;
            } else {
                Soumission__c s = [SELECT Statut__c FROM Soumission__c WHERE Id = :recordId LIMIT 1];
                wrapper.Status = s.Statut__c;
            }

            return wrapper;

        } catch (Exception e) {
            throw new AuraHandledException('Debug Apex: ' + e.getMessage() + ' | Stack: ' + e.getStackTraceString());
        }
    }

    // ── MODIFICATION 2 : Ajout de Structure dans le wrapper ──
    public class AODetailsWrapper {
        @AuraEnabled public String  Name;
        @AuraEnabled public String  Config;       // conservé pour rétrocompatibilité
        @AuraEnabled public String  Responses;
        @AuraEnabled public Boolean IsSubmitted;
        @AuraEnabled public String  Status;
        @AuraEnabled public String  SupplierName;
        @AuraEnabled public Map<String, String> FileNames;
        @AuraEnabled public String  Category;
        @AuraEnabled public Datetime DateLimite;
        // NOUVEAU : structure hiérarchique prête à l'emploi pour le LWC soumission
        @AuraEnabled public List<Map<String, Object>> Structure;
    }
    // ── FIN MODIFICATION 2 ──


    // =========================================================
    // SAUVEGARDE & SOUMISSION — inchangé
    // =========================================================
    @AuraEnabled
    public static Id saveSoumission(Id recordId, String jsonReponses, String status) {
        try {
            Id aoId = recordId;
            Soumission__c soum;
            Id supplierId = getSupplierId();

            if (supplierId == null) {
                throw new AuraHandledException('Votre compte utilisateur n\'est pas lié à un Fournisseur (Compte).');
            }

            if (recordId.getSObjectType().getDescribe().getName() == 'Soumission__c') {
                soum = [SELECT Id, Compte_Fournisseur__c FROM Soumission__c WHERE Id = :recordId LIMIT 1];
                if (soum.Compte_Fournisseur__c != supplierId) {
                    throw new AuraHandledException('Action non autorisée : Vous ne pouvez pas modifier la soumission d\'un autre fournisseur.');
                }
            } else {
                List<Soumission__c> existing = [SELECT Id FROM Soumission__c 
                                               WHERE Appel_Offres__c = :aoId 
                                               AND Compte_Fournisseur__c = :supplierId 
                                               LIMIT 1];
                if (!existing.isEmpty()) {
                    soum = existing[0];
                } else {
                    soum = new Soumission__c();
                    soum.Appel_Offres__c = aoId;
                    soum.Compte_Fournisseur__c = supplierId;
                    soum.Date_Soumission__c = Datetime.now();
                }
            }

            soum.Reponse__c        = jsonReponses;
            soum.Statut__c         = (status != null) ? status : 'Brouillon';
            soum.Date_Soumission__c = Datetime.now();
            upsert soum;

            linkFilesToSoumission(soum.Id, jsonReponses);

            if (soum.Statut__c == 'Soumis') {
                List<Conversation__c> existingConv = [SELECT Id FROM Conversation__c WHERE Soumission__c = :soum.Id LIMIT 1];
                Id convId;
                if (existingConv.isEmpty()) {
                    Conversation__c newConv = new Conversation__c(
                        Soumission__c = soum.Id,
                        Fournisseur__c = UserInfo.getUserId()
                    );
                    insert newConv;
                    convId = newConv.Id;
                } else {
                    convId = existingConv[0].Id;
                }

                Map<String, Object> respMap = (Map<String, Object>) JSON.deserializeUntyped(jsonReponses);
                if (respMap.containsKey('SUPPORT_MSG')) {
                    String supportMsg = (String) respMap.get('SUPPORT_MSG');
                    if (String.isNotBlank(supportMsg)) {
                        List<Message__c> existingMsgs = [SELECT Id FROM Message__c WHERE AO_Conversation__c = :convId LIMIT 1];
                        if (existingMsgs.isEmpty()) {
                            sendMessage(convId, supportMsg);
                        }
                    }
                }
            }

            return soum.Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // =========================================================
    // LINK FILES — inchangé
    // =========================================================
    private static void linkFilesToSoumission(Id soumissionId, String jsonReponses) {
        if (soumissionId == null || String.isBlank(jsonReponses)) return;

        Map<String, Object> respMap = (Map<String, Object>) JSON.deserializeUntyped(jsonReponses);
        Set<Id> docIds = new Set<Id>();

        for (Object val : respMap.values()) {
            if (val instanceof String) {
                String v = (String) val;
                if (v.startsWith('069')) docIds.add((Id) v);
            }
        }

        List<ContentDocumentLink> currentLinks = [
            SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :soumissionId
        ];

        List<ContentDocument> docsToDelete = new List<ContentDocument>();
        Set<Id> existingDocIds = new Set<Id>();

        for (ContentDocumentLink cdl : currentLinks) {
            if (!docIds.contains(cdl.ContentDocumentId)) {
                docsToDelete.add(new ContentDocument(Id = cdl.ContentDocumentId));
            } else {
                existingDocIds.add(cdl.ContentDocumentId);
            }
        }

        if (!docsToDelete.isEmpty()) delete docsToDelete;

        List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
        for (Id docId : docIds) {
            if (!existingDocIds.contains(docId)) {
                linksToInsert.add(new ContentDocumentLink(
                    ContentDocumentId = docId,
                    LinkedEntityId    = soumissionId,
                    ShareType         = 'V',
                    Visibility        = 'AllUsers'
                ));
            }
        }

        if (!linksToInsert.isEmpty()) insert linksToInsert;
    }

    // =========================================================
    // MESSAGERIE — inchangé
    // =========================================================
    public class MessageWrapper {
        @AuraEnabled public String   id;
        @AuraEnabled public String   text;
        @AuraEnabled public String   senderId;
        @AuraEnabled public String   senderName;
        @AuraEnabled public Datetime createdDate;
        @AuraEnabled public List<FileWrapper> files;
    }

    public class FileWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String title;
        @AuraEnabled public String extension;
        @AuraEnabled public String downloadUrl;
    }

    @AuraEnabled(cacheable=false)
    public static Id getConversationId(Id recordId) {
        try {
            Id soumId = recordId;
            if (recordId.getSObjectType().getDescribe().getName() == 'Appel_Offres__c') {
                Id supplierId = getSupplierId();
                List<Soumission__c> existing = [SELECT Id FROM Soumission__c 
                                               WHERE Appel_Offres__c = :recordId 
                                               AND Compte_Fournisseur__c = :supplierId 
                                               LIMIT 1];
                if (existing.isEmpty()) return null;
                soumId = existing[0].Id;
            }
            List<Conversation__c> convs = [SELECT Id FROM Conversation__c WHERE Soumission__c = :soumId LIMIT 1];
            return convs.isEmpty() ? null : convs[0].Id;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur Messagerie: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static List<MessageWrapper> getMessages(Id conversationId) {
        List<Message__c> msgs = [
            SELECT Id, Name, message__c, Sender__c, CreatedDate, CreatedBy.Name
            FROM Message__c 
            WHERE AO_Conversation__c = :conversationId 
            ORDER BY CreatedDate ASC
        ];

        Set<Id> entityIds = new Set<Id>();
        for (Message__c m : msgs) entityIds.add(m.Id);

        String communityPrefix = Site.getPathPrefix();
        if (communityPrefix == null) communityPrefix = '';

        Map<Id, List<FileWrapper>> entityToFiles = new Map<Id, List<FileWrapper>>();
        List<ContentDocumentLink> cdls = [
            SELECT ContentDocumentId, ContentDocument.Title, ContentDocument.FileExtension,
                   ContentDocument.LatestPublishedVersionId, LinkedEntityId
            FROM ContentDocumentLink WHERE LinkedEntityId IN :entityIds
        ];

        for (ContentDocumentLink cdl : cdls) {
            if (!entityToFiles.containsKey(cdl.LinkedEntityId))
                entityToFiles.put(cdl.LinkedEntityId, new List<FileWrapper>());
            FileWrapper fw   = new FileWrapper();
            fw.id            = cdl.ContentDocumentId;
            fw.title         = cdl.ContentDocument.Title;
            fw.extension     = cdl.ContentDocument.FileExtension;
            fw.downloadUrl   = communityPrefix + '/sfc/servlet.shepherd/version/download/' + cdl.ContentDocument.LatestPublishedVersionId;
            entityToFiles.get(cdl.LinkedEntityId).add(fw);
        }

        List<MessageWrapper> results = new List<MessageWrapper>();
        for (Message__c m : msgs) {
            MessageWrapper mw = new MessageWrapper();
            mw.id          = m.Id;
            mw.text        = m.message__c;
            mw.senderId    = m.Sender__c;
            mw.senderName  = m.CreatedBy.Name;
            mw.createdDate = m.CreatedDate;
            mw.files       = entityToFiles.containsKey(m.Id) ? entityToFiles.get(m.Id) : new List<FileWrapper>();
            results.add(mw);
        }
        return results;
    }

    @AuraEnabled
    public static Id sendMessage(Id conversationId, String text) {
        try {
            Message__c msg = new Message__c(
                AO_Conversation__c = conversationId,
                message__c         = text,
                Sender__c          = UserInfo.getUserId()
            );
            insert msg;
            return msg.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur envoi message: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void attachFileToMessage(Id messageId, Id contentDocumentId) {
        try {
            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.ContentDocumentId = contentDocumentId;
            cdl.LinkedEntityId    = messageId;
            cdl.ShareType         = 'I';
            cdl.Visibility        = 'AllUsers';
            insert cdl;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur attachement: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Id uploadContentVersion(String fileName, String base64Data) {
        try {
            if (String.isBlank(fileName) || String.isBlank(base64Data))
                throw new AuraHandledException('Missing file data');

            String cleaned = base64Data;
            Integer idx = cleaned.indexOf('base64,');
            if (idx > -1) cleaned = cleaned.substring(idx + 7);

            ContentVersion cv = new ContentVersion();
            cv.Title         = fileName;
            cv.PathOnClient  = fileName;
            cv.IsMajorVersion = true;
            cv.VersionData   = EncodingUtil.base64Decode(cleaned);
            insert cv;

            ContentVersion inserted = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
            return inserted.ContentDocumentId;
        } catch (Exception e) {
            throw new AuraHandledException('Upload error: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void deleteFile(Id contentDocumentId) {
        try {
            if (contentDocumentId == null) return;
            List<ContentDocument> docs = [SELECT Id FROM ContentDocument WHERE Id = :contentDocumentId LIMIT 1];
            if (!docs.isEmpty()) delete docs;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur suppression fichier: ' + e.getMessage());
        }
    }

    private static Id getSupplierId() {
        User currentUser = [SELECT Contact.AccountId FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        if (currentUser.Contact != null && currentUser.Contact.AccountId != null)
            return currentUser.Contact.AccountId;
        return null;
    }

    @AuraEnabled(cacheable=true)
    public static List<Soumission__c> getMySoumissions() {
        Id supplierId = getSupplierId();
        return [
            SELECT Id, Name, Appel_Offres__r.Name, Statut__c, Date_Soumission__c,
                   (SELECT Id FROM Conversations__r LIMIT 1)
            FROM Soumission__c 
            WHERE Compte_Fournisseur__c = :supplierId
            ORDER BY CreatedDate DESC
        ];
    }
}