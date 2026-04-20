public with sharing class FileController {
    
    // Cette méthode cherche le dernier fichier PDF attaché au record
    @AuraEnabled(cacheable=true)
    public static String getLatestPdfId(Id recordId) {
        List<ContentDocumentLink> links = [
            SELECT ContentDocumentId 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :recordId 
            AND ContentDocument.FileType = 'PDF'
            ORDER BY ContentDocument.CreatedDate DESC 
            LIMIT 1
        ];
        
        if (!links.isEmpty()) {
            return links[0].ContentDocumentId;
        }
        return null; // Pas de fichier trouvé
    }
}