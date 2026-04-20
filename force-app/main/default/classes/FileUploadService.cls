public with sharing class FileUploadService {
    @AuraEnabled
    public static Id uploadAndLinkFile(String fileName, String base64Data, List<Id> targetRecordIds) {
        if (String.isBlank(fileName) || String.isBlank(base64Data)) {
            throw new AuraHandledException('File name and base64 data are required');
        }
        
        if (targetRecordIds == null || targetRecordIds.isEmpty()) {
            throw new AuraHandledException('At least one target record ID is required');
        }

        Blob fileBody;
        try {
            fileBody = EncodingUtil.base64Decode(base64Data);
        } catch (Exception e) {
            throw new AuraHandledException('Invalid base64 data');
        }

        ContentVersion cv = new ContentVersion();
        cv.Title = fileName;
        cv.PathOnClient = fileName;
        cv.VersionData = fileBody;
        try {
            insert cv;
        } catch (DmlException e) {
            throw new AuraHandledException('Unable to create ContentVersion: ' + e.getMessage());
        }

        // Retrieve ContentDocumentId
        ContentVersion insertedCv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
        Id contentDocumentId = insertedCv.ContentDocumentId;

        // Avoid duplicates: query existing links
        Set<String> existingKeys = new Set<String>();
        for (ContentDocumentLink cdl : [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE ContentDocumentId = :contentDocumentId AND LinkedEntityId IN :targetRecordIds]) {
            existingKeys.add(cdl.ContentDocumentId + '_' + cdl.LinkedEntityId);
        }

        List<ContentDocumentLink> linksToCreate = new List<ContentDocumentLink>();
        for (Id targetId : targetRecordIds) {
            String key = contentDocumentId + '_' + targetId;
            if (!existingKeys.contains(key)) {
                linksToCreate.add(new ContentDocumentLink(
                    ContentDocumentId = contentDocumentId,
                    LinkedEntityId = targetId,
                    ShareType = 'V',
                    Visibility = 'AllUsers'
                ));
            }
        }

        if (!linksToCreate.isEmpty()) {
            try {
                insert linksToCreate;
            } catch (DmlException e) {
                throw new AuraHandledException('Unable to create ContentDocumentLink: ' + e.getMessage());
            }
        }

        return contentDocumentId;
    }
}