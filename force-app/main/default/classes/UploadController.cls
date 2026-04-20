public with sharing class UploadController {
    @AuraEnabled
    public static Map<String, String> createContentVersion(String fileName, String base64Data, Id parentId) {
        try {
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName != null ? fileName.replaceAll('\\.csv$', '') : 'uploaded_file';
            cv.PathOnClient = fileName;
            cv.VersionData = EncodingUtil.base64Decode(base64Data);
            if (parentId != null) cv.FirstPublishLocationId = parentId;
            insert cv;
            cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
            Map<String, String> res = new Map<String, String>();
            res.put('contentVersionId', cv.Id);
            res.put('contentDocumentId', cv.ContentDocumentId);
            return res;
        } catch (Exception e) {
            throw new AuraHandledException('Upload failed: ' + e.getMessage());
        }
    }
}