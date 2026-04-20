public without sharing class MessageController {

    // Utils
    private static String quoted(Id idVal) {
        return '\'' + String.escapeSingleQuotes(String.valueOf(idVal)) + '\'';
    }
    // File Upload
    
    /**
     * @description Uploads a file and creates a ContentVersion with public distribution link
     * @param fileName Name of the file
     * @param base64Data Base64 encoded file content
     * @return Public distribution URL for the uploaded file
     */
    @AuraEnabled
    public static String uploadFileContent(String fileName, String base64Data) {
        if (String.isBlank(fileName) || String.isBlank(base64Data)) {
            throw new AuraHandledException('File name and content are required');
        }

        try {
            // Create ContentVersion
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.PathOnClient = fileName;
            cv.VersionData = EncodingUtil.base64Decode(base64Data);
            insert cv;

            // Get the inserted ContentVersion with ContentDocumentId
            ContentVersion insertedVersion = [
                SELECT Id, ContentDocumentId
                FROM ContentVersion 
                WHERE Id = :cv.Id 
                LIMIT 1
            ];
            
            // Create ContentDistribution for public access
            ContentDistribution cd = new ContentDistribution();
            cd.Name = fileName;
            cd.ContentVersionId = insertedVersion.Id;
            cd.PreferencesAllowViewInBrowser = true;
            cd.PreferencesAllowOriginalDownload = true;
            insert cd;
            
            // Get the public URL
            ContentDistribution dist = [
                SELECT DistributionPublicUrl 
                FROM ContentDistribution 
                WHERE Id = :cd.Id 
                LIMIT 1
            ];
            
            System.debug('Created public link for ' + fileName + ': ' + dist.DistributionPublicUrl);
            return dist.DistributionPublicUrl;
        } catch (Exception ex) {
            System.debug('File upload failed: ' + ex.getMessage());
            throw new AuraHandledException('File upload failed: ' + ex.getMessage());
        }
    }
    // Messages

    @AuraEnabled(cacheable=false)
    public static List<MessageWrapper> getMessages(Id conversationId) {
        if (conversationId == null) {
            return new List<MessageWrapper>();
        }

        Map<String, Schema.SObjectField> msgFields = getMessageFields();
        if (msgFields == null) {
            return new List<MessageWrapper>();
        }

        String convField = detectConversationField(msgFields);
        if (convField == null) {
            return new List<MessageWrapper>();
        }

        List<String> selects = buildMessageSelects(msgFields);

        String soql =
            'SELECT ' + String.join(selects, ',') +
            ' FROM Message__c' +
            ' WHERE ' + convField + ' = ' + quoted(conversationId) +
            ' ORDER BY CreatedDate ASC';

        try {
            List<Message__c> records = (List<Message__c>) Database.query(soql);
            return wrapMessages(records, msgFields);
        } catch (Exception ex) {
            return new List<MessageWrapper>();
        }
    }

    @AuraEnabled
    public static MessageWrapper sendMessage(Id conversationId, String text, List<Id> contentDocumentIds) {
        if (conversationId == null) {
            return null;
        }

        Map<String, Schema.SObjectField> msgFields = getMessageFields();
        if (msgFields == null) {
            return null;
        }

        String convField = detectConversationField(msgFields);
        if (convField == null) {
            return null;
        }

        Message__c msg = new Message__c();
        msg.put(convField, conversationId);

        if (msgFields.containsKey('Message__c')) {
            msg.put('Message__c', text);
        }

        if (msgFields.containsKey('Sender__c')) {
            msg.put('Sender__c', UserInfo.getUserId());
        }

        try {
            insert msg;
            
            // Link files if provided
            if (contentDocumentIds != null && !contentDocumentIds.isEmpty()) {
                linkFilesToMessage(msg.Id, contentDocumentIds);
            }
        } catch (DmlException ex) {
            throw new AuraHandledException(
                'Failed to create message: ' + ex.getMessage()
            );
        }

        // Re-query for UI consistency
        List<String> selects = buildMessageSelects(msgFields);
        String soql =
            'SELECT ' + String.join(selects, ',') +
            ' FROM Message__c WHERE Id = ' + quoted(msg.Id) + ' LIMIT 1';

        try {
            Message__c record = (Message__c) Database.query(soql)[0];
            List<MessageWrapper> wrapped = wrapMessages(new List<Message__c>{record}, msgFields);
            return wrapped.isEmpty() ? null : wrapped[0];
        } catch (Exception ex) {
            return wrapMessage(msg, msgFields);
        }
    }

    // Conversation

    /**
     * @description Links files to a message record
     * @param messageId Message record to link files to
     * @param contentDocumentIds List of ContentDocument IDs to link
     * @return Number of files linked
     */
    @AuraEnabled
    public static Integer linkFilesToMessage(Id messageId, List<Id> contentDocumentIds) {
        if (messageId == null || contentDocumentIds == null || contentDocumentIds.isEmpty()) {
            return 0;
        }

        List<ContentDocumentLink> linksToCreate = new List<ContentDocumentLink>();
        
        // Get existing links to avoid duplicates
        Set<Id> existingDocIds = new Set<Id>();
        for (ContentDocumentLink cdl : [
            SELECT ContentDocumentId 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :messageId
        ]) {
            existingDocIds.add(cdl.ContentDocumentId);
        }

        for (Id docId : contentDocumentIds) {
            if (!existingDocIds.contains(docId)) {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = docId;
                cdl.LinkedEntityId = messageId;
                cdl.ShareType = 'V';
                cdl.Visibility = 'AllUsers';
                linksToCreate.add(cdl);
            }
        }

        if (!linksToCreate.isEmpty()) {
            try {
                insert linksToCreate;
            } catch (DmlException ex) {
                throw new AuraHandledException('Failed to link files: ' + ex.getMessage());
            }
        }

        return linksToCreate.size();
    }

    /**
     * @description Gets files attached to a message
     * @param messageId Message record ID
     * @return List of file information
     */
    @AuraEnabled(cacheable=false)
    public static List<FileAttachment> getMessageFiles(Id messageId) {
        if (messageId == null) {
            return new List<FileAttachment>();
        }

        List<FileAttachment> files = new List<FileAttachment>();
        
        for (ContentDocumentLink cdl : [
            SELECT ContentDocument.Id, 
                   ContentDocument.Title, 
                   ContentDocument.FileExtension,
                   ContentDocument.ContentSize
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :messageId
            ORDER BY ContentDocument.CreatedDate DESC
        ]) {
            FileAttachment fa = new FileAttachment();
            fa.documentId = cdl.ContentDocument.Id;
            fa.title = cdl.ContentDocument.Title;
            fa.fileExtension = cdl.ContentDocument.FileExtension;
            fa.contentSize = cdl.ContentDocument.ContentSize;
            files.add(fa);
        }

        return files;
    }

    @AuraEnabled
    public static Id getOrCreateConversation(Id soumissionId) {
        if (soumissionId == null) {
            return null;
        }

        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();

        String convObj =
            gd.containsKey('Conversation__c') ? 'Conversation__c' :
            gd.containsKey('AO_Conversation__c') ? 'AO_Conversation__c' :
            null;

        if (convObj == null) {
            return null;
        }

        Map<String, Schema.SObjectField> fields =
            gd.get(convObj).getDescribe().fields.getMap();

        String soumField = fields.containsKey('Soumission__c')
            ? 'Soumission__c'
            : null;

        if (soumField == null) {
            for (String f : fields.keySet()) {
                if (f.toLowerCase().contains('soumission')) {
                    soumField = f;
                    break;
                }
            }
        }

        if (soumField == null) {
            return null;
        }

        List<SObject> existing = Database.query(
            'SELECT Id FROM ' + convObj +
            ' WHERE ' + soumField + ' = ' + quoted(soumissionId) +
            ' LIMIT 1'
        );

        if (!existing.isEmpty()) {
            return (Id) existing[0].get('Id');
        }

        SObject conv = gd.get(convObj).newSObject();
        conv.put(soumField, soumissionId);
        insert conv;

        return (Id) conv.get('Id');
    }

    // Unread helpers

    @AuraEnabled(cacheable=true)
    public static Map<Id, Boolean> getUnreadForConversations(List<Id> conversationIds) {
        Map<Id, Boolean> result = new Map<Id, Boolean>();
        if (conversationIds == null || conversationIds.isEmpty()) return result;

        Id currentUserId = UserInfo.getUserId();

        // Determine the conversation lookup field on Message__c dynamically
        Map<String, Schema.SObjectField> msgFields = getMessageFields();
        String convField = (msgFields != null) ? detectConversationField(msgFields) : null;
        if (convField == null) {
            for (Id cid : conversationIds) result.put(cid, false);
            return result;
        }

        // Build quoted id list for dynamic SOQL
        List<String> qIds = new List<String>();
        for (Id i : conversationIds) qIds.add(quoted(i));
        String idsList = '(' + String.join(qIds, ',') + ')';

        // Query messages ordered by CreatedDate DESC and pick the first per conversation
        String senderField = msgFields.containsKey('Sender__c') ? 'Sender__c' : (msgFields.containsKey('From_User__c') ? 'From_User__c' : null);
        String selectSender = (senderField != null) ? ',' + senderField : '';

        String soql = 'SELECT Id, ' + convField + ', CreatedDate' + selectSender + ', CreatedById' +
            ' FROM Message__c' +
            ' WHERE ' + convField + ' IN ' + idsList +
            ' ORDER BY CreatedDate DESC';

        List<SObject> msgs = Database.query(soql);

        Map<Id, SObject> lastMsgByConv = new Map<Id, SObject>();
        for (SObject s : msgs) {
            Id convId = (Id) s.get(convField);
            if (convId == null) continue;
            if (!lastMsgByConv.containsKey(convId)) lastMsgByConv.put(convId, s);
        }

        for (Id cid : conversationIds) {
            Boolean unread = false;
            if (lastMsgByConv.containsKey(cid)) {
                SObject last = lastMsgByConv.get(cid);
                Id senderId = null;
                if (senderField != null && last.get(senderField) != null) senderId = (Id) last.get(senderField);
                if (senderId == null) senderId = (Id) last.get('CreatedById');
                unread = (senderId != currentUserId);
            }
            result.put(cid, unread);
        }

        return result;
    }

    @AuraEnabled(cacheable=true)
    public static Map<Id, Boolean> getUnreadForSoumissions(List<Id> soumissionIds) {
        Map<Id, Boolean> result = new Map<Id, Boolean>();
        if (soumissionIds == null || soumissionIds.isEmpty()) return result;

        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        String convObj =
            gd.containsKey('Conversation__c') ? 'Conversation__c' :
            gd.containsKey('AO_Conversation__c') ? 'AO_Conversation__c' :
            null;

        if (convObj == null) {
            for (Id s : soumissionIds) result.put(s, false);
            return result;
        }

        // determine the soumission lookup field on the conversation object dynamically
        Map<String, Schema.SObjectField> convFields = gd.get(convObj).getDescribe().fields.getMap();
        String soumField = convFields.containsKey('Soumission__c') ? 'Soumission__c' : null;
        if (soumField == null) {
            for (String f : convFields.keySet()) {
                if (f.toLowerCase().contains('soumission')) {
                    soumField = f;
                    break;
                }
            }
        }

        if (soumField == null) {
            for (Id s : soumissionIds) result.put(s, false);
            return result;
        }

        // build dynamic IN list for SOQL
        List<String> qIds = new List<String>();
        for (Id i : soumissionIds) qIds.add(quoted(i));
        String idsList = '(' + String.join(qIds, ',') + ')';

        String soql = 'SELECT Id, ' + soumField + ' FROM ' + convObj + ' WHERE ' + soumField + ' IN ' + idsList;
        List<SObject> convs = Database.query(soql);

        Map<Id, Id> soumToConv = new Map<Id, Id>();
        for (SObject c : convs) {
            Id soum = (Id) c.get(soumField);
            if (soum != null) soumToConv.put(soum, (Id) c.get('Id'));
        }

        // For soumissions without conversations, mark unread false
        for (Id s : soumissionIds) {
            if (!soumToConv.containsKey(s)) result.put(s, false);
        }

        if (soumToConv.isEmpty()) return result;

        // Reuse existing method to compute unread for conversation ids
        List<Id> convIds = new List<Id>(soumToConv.values());
        Map<Id, Boolean> convUnread = getUnreadForConversations(convIds);

        // Map back to soumission ids
        for (Id s : soumissionIds) {
            if (soumToConv.containsKey(s)) {
                Id cid = soumToConv.get(s);
                result.put(s, convUnread.containsKey(cid) ? convUnread.get(cid) : false);
            }
        }

        return result;
    }

    // Helpers

    private static Map<String, Schema.SObjectField> getMessageFields() {
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        return gd.containsKey('Message__c')
            ? gd.get('Message__c').getDescribe().fields.getMap()
            : null;
    }

    private static String detectConversationField(
        Map<String, Schema.SObjectField> msgFields
    ) {
        if (msgFields.containsKey('Conversation__c')) return 'Conversation__c';
        if (msgFields.containsKey('AO_Conversation__c')) return 'AO_Conversation__c';

        for (String f : msgFields.keySet()) {
            if (f.toLowerCase().contains('conversation')) {
                return f;
            }
        }
        return null;
    }

    private static List<String> buildMessageSelects(
        Map<String, Schema.SObjectField> msgFields
    ) {
        List<String> selects = new List<String>{
            'Id',
            'CreatedDate',
            'CreatedById',
            'CreatedBy.Name'
        };

        if (msgFields.containsKey('Message__c')) {
            selects.add('Message__c');
        }
        if (msgFields.containsKey('Sender__c')) {
            selects.add('Sender__c');
            selects.add('Sender__r.Name');
        }
        return selects;
    }

    private static List<MessageWrapper> wrapMessages(
        List<Message__c> records,
        Map<String, Schema.SObjectField> msgFields
    ) {
        List<MessageWrapper> result = new List<MessageWrapper>();
        for (Message__c rec : records) {
            result.add(wrapMessage(rec, msgFields));
        }
        return result;
    }

    private static MessageWrapper wrapMessage(
        Message__c msg,
        Map<String, Schema.SObjectField> msgFields
    ) {
        MessageWrapper w = new MessageWrapper();
        w.Id = msg.Id;
        w.CreatedDate = msg.CreatedDate;
        w.CreatedById = msg.CreatedById;
        w.CreatedByName = msg.CreatedBy?.Name;

        if (msgFields.containsKey('Message__c')) {
            w.MessageText = (String) msg.get('Message__c');
        }
        if (msgFields.containsKey('Sender__c')) {
            w.SenderId = (Id) msg.get('Sender__c');
            try {
                SObject senderRel = msg.getSObject('Sender__r');
                if (senderRel != null) {
                    w.SenderName = (String) senderRel.get('Name');
                }
            } catch (Exception e) {
                w.SenderName = null;
            }
        }
        
        // Get file attachments
        w.attachments = getMessageFiles(msg.Id);
        
        return w;
    }

    // Wrapper Class
    public class MessageWrapper {
        @AuraEnabled public Id Id;
        @AuraEnabled public DateTime CreatedDate;
        @AuraEnabled public Id CreatedById;
        @AuraEnabled public String CreatedByName;
        @AuraEnabled public String MessageText;
        @AuraEnabled public Id SenderId;
        @AuraEnabled public String SenderName;
        @AuraEnabled public List<FileAttachment> attachments;
    }

    public class FileAttachment {
        @AuraEnabled public Id documentId;
        @AuraEnabled public String title;
        @AuraEnabled public String fileExtension;
        @AuraEnabled public Integer contentSize;
    }
}