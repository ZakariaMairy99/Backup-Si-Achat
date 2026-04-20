public with sharing class AO_FilePickerController {

    public class FileInfo {
        @AuraEnabled public String contentDocumentId;
        @AuraEnabled public String title;
        @AuraEnabled public String downloadUrl;
        @AuraEnabled public String filePrefix;
        @AuraEnabled public String fileExtension;
        @AuraEnabled public Integer fileSize;
    }

    public class LabelInfo {
        @AuraEnabled public String label;
        @AuraEnabled public String developerName;
    }

    @AuraEnabled(cacheable=true)
    public static List<String> getAvailableFileTypes(Id recordId, String objectApiName){
        List<String> out = new List<String>();
        try{
            // Query custom metadata AO_UploadFile__mdt for available file types
            for(AO_UploadFile__mdt m : [SELECT MasterLabel, DeveloperName, Type_de_Fichier__c FROM AO_UploadFile__mdt ORDER BY MasterLabel ASC]){
                if(String.isNotBlank(m.MasterLabel)) out.add(m.MasterLabel);
                else out.add(m.DeveloperName);
            }
        }catch(Exception e){
            // ignore and return empty list
        }
        return out;
    }

    @AuraEnabled(cacheable=true)
    public static List<String> getAvailableFileExtensions(){
        List<String> out = new List<String>();
        try{
            for(AO_UploadFile__mdt m : [SELECT Type_de_Fichier__c FROM AO_UploadFile__mdt WHERE Type_de_Fichier__c != NULL]){
                String v = m.Type_de_Fichier__c != null ? m.Type_de_Fichier__c.trim() : '';
                if(String.isBlank(v)) continue;
                if(!v.startsWith('.')) v = '.' + v.replaceAll('^\\.+', '');
                if(!out.contains(v)) out.add(v);
            }
        }catch(Exception e){
            // ignore
        }
        return out;
    }

    @AuraEnabled(cacheable=true)
    public static List<LabelInfo> getLabelsForRecord(Id recordId, String objectApiName){
        List<LabelInfo> out = new List<LabelInfo>();
        if(recordId == null) return out;
        try{
            Set<String> seen = new Set<String>();
            
            // Query all metadata for this object type
            if(String.isNotBlank(objectApiName)){
                List<AO_UploadFile__mdt> metadata = [
                    SELECT DeveloperName, MasterLabel
                    FROM AO_UploadFile__mdt
                    WHERE Object__c = :objectApiName
                    ORDER BY MasterLabel ASC NULLS LAST, DeveloperName ASC
                ];
                for(AO_UploadFile__mdt m : metadata){
                    if(!seen.contains(m.DeveloperName)){
                        LabelInfo li = new LabelInfo();
                        li.developerName = m.DeveloperName;
                        li.label = String.isNotBlank(m.MasterLabel) ? m.MasterLabel : m.DeveloperName;
                        out.add(li);
                        seen.add(m.DeveloperName);
                    }
                }
            }
        }catch(Exception ex){
            // ignore and return empty
        }
        return out;
    }

    @AuraEnabled
    public static String uploadAndLinkContentVersion(Id recordId, String developerName, String fileName, String base64Data, String contentType){
        if(recordId == null || String.isBlank(developerName) || String.isBlank(fileName) || String.isBlank(base64Data)){
            throw new AuraHandledException('Missing required parameters');
        }
        try{
            // ensure base64 has no data:prefix
            String b64 = base64Data;
            if(b64.contains(',')) b64 = b64.substring(b64.indexOf(',')+1);
            Blob bin = EncodingUtil.base64Decode(b64);
            String title = developerName + '_' + fileName;
            ContentVersion cv = new ContentVersion();
            cv.Title = title;
            cv.PathOnClient = fileName;
            cv.VersionData = bin;
            // store developerName in Description so other processes can read mapping metadata
            cv.Description = developerName;
            // ensure file is published directly to the target record (creates ContentDocumentLink on insert)
            cv.FirstPublishLocationId = recordId;
            insert cv;
            // query for ContentDocumentId
            cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
            Id cdId = cv.ContentDocumentId;
            if(cdId != null){
                // Ensure a ContentDocumentLink exists; insert if absent.
                try{
                    Integer existing = [SELECT count() FROM ContentDocumentLink WHERE ContentDocumentId = :cdId AND LinkedEntityId = :recordId];
                    if(existing == 0){
                        ContentDocumentLink cdl = new ContentDocumentLink(ContentDocumentId = cdId, LinkedEntityId = recordId, ShareType = 'V', Visibility = 'AllUsers');
                        insert cdl;
                    }
                    return '{"cdId":"' + String.valueOf(cdId) + '","linked":true,"message":"Linked"}';
                }catch(Exception e){
                    return '{"cdId":"' + String.valueOf(cdId) + '","linked":false,"message":"' + String.escapeSingleQuotes(e.getMessage()) + '"}';
                }
            }
            return '{"cdId":null,"linked":false,"message":"No ContentDocumentId after upload"}';
        }catch(Exception e){
            throw new AuraHandledException('Upload failed: ' + e.getMessage());
        }
    }

    // getAvailableFileTypes removed: Flow will retrieve AO_UploadFile__mdt directly

    @AuraEnabled
    public static List<FileInfo> getFilesForRecord(Id recordId, String objectApiName, List<String> labels){
        List<FileInfo> out = new List<FileInfo>();
        if(recordId == null) return out;
        Set<String> filterLabels = (labels == null) ? new Set<String>() : new Set<String>(labels);
        try{
            // if no labels were passed, query metadata by object type
            if((labels == null || labels.isEmpty()) && String.isNotBlank(objectApiName)){
                try{
                    List<AO_UploadFile__mdt> metadata = [
                        SELECT DeveloperName
                        FROM AO_UploadFile__mdt
                        WHERE Object__c = :objectApiName
                    ];
                    for(AO_UploadFile__mdt m : metadata){
                        if(String.isNotBlank(m.DeveloperName)){
                            filterLabels.add(m.DeveloperName);
                        }
                    }
                } catch(Exception e){
                    // ignore query issues
                }
            }

            // fetch contentdocumentlinks for the record
            List<ContentDocumentLink> links = [
                SELECT ContentDocumentId, ContentDocument.Title, ContentDocument.LatestPublishedVersionId, ContentDocument.LatestPublishedVersion.FileExtension, ContentDocument.LatestPublishedVersion.ContentSize
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :recordId
            ];

            for(ContentDocumentLink l : links){
                String title = l.ContentDocument.Title;
                String prefix = title != null && title.contains('_') ? title.split('_')[0] : title;
                if(filterLabels.isEmpty() || filterLabels.contains(prefix)){
                    FileInfo fi = new FileInfo();
                    fi.contentDocumentId = l.ContentDocumentId;
                    fi.title = title;
                    fi.filePrefix = prefix;
                    fi.fileExtension = (l.ContentDocument.LatestPublishedVersion != null) ? l.ContentDocument.LatestPublishedVersion.FileExtension : null;
                    fi.fileSize = (l.ContentDocument.LatestPublishedVersion != null) ? Integer.valueOf(l.ContentDocument.LatestPublishedVersion.ContentSize) : null;
                    if(l.ContentDocument.LatestPublishedVersionId != null){
                        fi.downloadUrl = '/sfc/servlet.shepherd/version/download/' + l.ContentDocument.LatestPublishedVersionId;
                    } else {
                        fi.downloadUrl = '/sfc/servlet.shepherd/document/download/' + l.ContentDocumentId;
                    }
                    out.add(fi);
                }
            }

        }catch(Exception ex){
            throw new AuraHandledException('Error fetching files: ' + ex.getMessage());
        }
        return out;
    }

    @AuraEnabled
    public static Integer linkFilesByLabels(Id targetRecordId, List<String> labels){
        if(targetRecordId == null || labels == null || labels.isEmpty()) return 0;
        try{
            Set<String> trimmed = new Set<String>();
            for(String s : labels){
                if(String.isNotBlank(s)) trimmed.add(s.trim());
            }
            if(trimmed.isEmpty()) return 0;

            // find ContentDocument ids whose title starts with any of the given labels followed by underscore or exact match
            List<ContentDocument> docs = new List<ContentDocument>();
            for(String lbl : trimmed){
                String likePattern = String.escapeSingleQuotes(lbl) + '\\_%';
                // query documents starting with label_ or exact label
                List<ContentDocument> found = [SELECT Id FROM ContentDocument WHERE Title LIKE :likePattern OR Title = :lbl];
                for(ContentDocument cd : found) docs.add(cd);
            }
            Set<Id> cdIds = new Set<Id>();
            for(ContentDocument cd : docs) cdIds.add(cd.Id);
            if(cdIds.isEmpty()) return 0;

            // link files directly: create ContentDocumentLink records, avoid duplicates
            Set<Id> existingLinked = new Set<Id>();
            for(ContentDocumentLink cdl : [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :targetRecordId AND ContentDocumentId IN :cdIds]){
                existingLinked.add(cdl.ContentDocumentId);
            }
            List<ContentDocumentLink> toInsert = new List<ContentDocumentLink>();
            for(Id cdId : cdIds){
                if(!existingLinked.contains(cdId)){
                    ContentDocumentLink cdl = new ContentDocumentLink();
                    cdl.ContentDocumentId = cdId;
                    cdl.LinkedEntityId = targetRecordId;
                    cdl.ShareType = 'V';
                    cdl.Visibility = 'AllUsers';
                    toInsert.add(cdl);
                }
            }
            if(!toInsert.isEmpty()) insert toInsert;
            return toInsert.size();
        }catch(Exception ex){
            throw new AuraHandledException('Error linking files by labels: ' + ex.getMessage());
        }
    }

    public class InvocableRequest {
        @InvocableVariable(required=true) public Id recordId;
        @InvocableVariable public List<String> labels;
        @InvocableVariable public String labelsCsv;
    }

    public class InvocableResult {
        @InvocableVariable public Integer linkedCount;
    }

    @InvocableMethod(label='Link files (labels or CSV)')
    public static List<InvocableResult> linkFilesInv(List<InvocableRequest> requests){
        List<InvocableResult> results = new List<InvocableResult>();
        if(requests == null) return results;
        for(InvocableRequest req : requests){
            InvocableResult r = new InvocableResult();
            try{
                List<String> labels = new List<String>();
                if(req.labels != null) labels.addAll(req.labels);
                if(String.isNotBlank(req.labelsCsv)){
                    for(String s : req.labelsCsv.split(',')){
                        String t = s != null ? s.trim() : '';
                        if(String.isNotBlank(t)) labels.add(t);
                    }
                }
                // dedupe and trim
                Set<String> uniq = new Set<String>();
                for(String s : labels) if(String.isNotBlank(s)) uniq.add(s.trim());
                r.linkedCount = linkFilesByLabels(req.recordId, new List<String>(uniq));
            }catch(Exception ex){
                r.linkedCount = 0;
            }
            results.add(r);
        }
        return results;
    }
}