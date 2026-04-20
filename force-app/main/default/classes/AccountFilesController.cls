public with sharing class AccountFilesController {

    public class FileDto { 
        @AuraEnabled public String contentDocumentId;
        @AuraEnabled public String contentVersionId;
        @AuraEnabled public String title;
        @AuraEnabled public String fileType;
        @AuraEnabled public String fileExtension;
        @AuraEnabled public String downloadUrl;
        @AuraEnabled public String previewUrl;
        @AuraEnabled public Datetime lastModifiedDate;
    }

    @AuraEnabled(cacheable=true)
    public static List<FileDto> getFilesForRecord(Id recordId, String extensionFilter) {
        List<ContentDocumentLink> links = [
            SELECT ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :recordId
            AND Visibility IN ('AllUsers', 'InternalUsers')
        ];

        if (links.isEmpty()) return new List<FileDto>();

        List<Id> docIds = new List<Id>();
        for (ContentDocumentLink l : links) {
            docIds.add(l.ContentDocumentId);
        }

        List<ContentVersion> versions = [
            SELECT Id, ContentDocumentId, Title, FileType, FileExtension, LastModifiedDate
            FROM ContentVersion
            WHERE IsLatest = true
            AND ContentDocumentId IN :docIds
        ];

        List<FileDto> results = new List<FileDto>();
        for (ContentVersion cv : versions) {
            FileDto dto = new FileDto();
            dto.contentDocumentId = cv.ContentDocumentId;
            dto.contentVersionId = cv.Id;
            dto.title = cv.Title;
            dto.fileType = cv.FileType;
            dto.fileExtension = cv.FileExtension;
            dto.lastModifiedDate = cv.LastModifiedDate;
            dto.downloadUrl = '/sfc/servlet.shepherd/version/download/' + cv.Id;
            dto.previewUrl  = '/sfc/servlet.shepherd/filePreview?fileId=' + cv.Id;
            results.add(dto);
        }
        return results;
    }

    // MÉTHODE POUR RENOMMER
    @AuraEnabled
    public static void updateFileTitle(Id contentDocumentId, String newTitle) {
        try {
            ContentVersion cv = [
                SELECT Id, Title
                FROM ContentVersion
                WHERE ContentDocumentId = :contentDocumentId
                AND IsLatest = true
                LIMIT 1
            ];
            cv.Title = newTitle;
            update cv;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur : ' + e.getMessage());
        }
    }
}