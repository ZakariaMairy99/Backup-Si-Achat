/**
* @author team test
* @date Création 
* @date Modification 
* @description DA_007_UploadFile - Upload file
*/
public with sharing class UploadFileController{

    @AuraEnabled
    public static List<WR008_UploadFileWrapper> getFiles( Id recordId, String objectApiName ){
        
        User currentUser;
        List<WR008_UploadFileWrapper> filesWrapper = new List<WR008_UploadFileWrapper>();
        Map<String, ContentDocumentLink> mapFileNameCententDocLink = new Map<String, ContentDocumentLink>();
        
        String recordTypeDevName = '';

        List<SObject> sObjects = DM000_sObjectDescriber.getRecordById(objectApiName, DM000_sObjectDescriber.constructFieldListForQueryFrom(objectApiName) ,new Set<Id> {recordId});
        if(sObjects != null && sObjects.size() > 0){
            Sobject currentSObject = sObjects[0];
            if(ObjectUtils.doesFieldExist(currentSObject, 'RecordTypeId')){
                recordTypeDevName = ObjectUtils.getRecordTypeDevlopperNameById(objectApiName, (String) currentSObject.get('RecordTypeId'));
            }
        }
        
        try{
            List<User> users = DM000_sObjectDescriber.getRecordById('User','Id , Country__c, Profile.Name',new Set<Id> {UserInfo.getUserId()});
            List<ContentDocumentLink> recordContentDocumentLinks = EM022_ContentDocument.getListContenDocumentLinkByIds(recordId);
                            system.debug('gggggggggggggggggggggg'+users);

            for(ContentDocumentLink contentDocumentLink : recordContentDocumentLinks){
                List<String> fileNameSections = contentDocumentLink.ContentDocument.Title.split('_');
                if(fileNameSections != null && fileNameSections.size() > 0){
                    mapFileNameCententDocLink.put(fileNameSections[0], contentDocumentLink);
                }
            }
            if(users != null && users.size() > 0 ){
                currentUser = users[0];
                
                List<DA_UploadFile__mdt> filesSettings = EM022_ContentDocument.getMetadaFileUpload(currentUser.Country__c, objectApiName, currentUser.Profile.Name);
                List<DA_UploadFile__mdt> filesToDisplay = new List<DA_UploadFile__mdt>();
                system.debug('ffffffffffffffffff'+filesSettings);
                for(DA_UploadFile__mdt fileSetting : filesSettings){
                    if(String.isNotEmpty(recordTypeDevName) && String.isNotEmpty(fileSetting.RecordType__c) && fileSetting.RecordType__c == recordTypeDevName){
                        filesToDisplay.add(fileSetting);
                    }
                }

                if(filesToDisplay.size() == 0){
                    for(DA_UploadFile__mdt fileSetting : filesSettings){
                        if(String.isEmpty(fileSetting.RecordType__c)){
                            filesToDisplay.add(fileSetting);
                        }
                    }
                }

                for(DA_UploadFile__mdt fileSetting : filesToDisplay){
                    WR008_UploadFileWrapper fileWrapper = new WR008_UploadFileWrapper();
                    fileWrapper.fileLabel 					= fileSetting.Label__c;
                    fileWrapper.finishUploadSuccessMessage	= fileSetting.SuccessMessage__c;
                    fileWrapper.fieldAPIName				= fileSetting.FieldAPIName__c;
                    
                    if(mapFileNameCententDocLink.containsKey(fileSetting.Label__c)){
                        fileWrapper.alreadyUploaded = true;
                        fileWrapper.contentDocumentId = mapFileNameCententDocLink.get(fileSetting.Label__c).ContentDocumentId;
                    }else{
                        fileWrapper.alreadyUploaded = false;
                    }
                    filesWrapper.add(fileWrapper);
                }
            }
        }catch(Exception ex){
            throw new AuraHandledException(ex.getMessage());
        }
        return filesWrapper;
    }

    @AuraEnabled
    public static WR008_UploadFileWrapper renameLastFileToMatchMdt( Id recordId, String objectApiName, WR008_UploadFileWrapper fileWrapper ){
        List<SObject> sObjects = DM000_sObjectDescriber.getRecordById(objectApiName,'Id ,' + fileWrapper.fieldAPIName ,new Set<Id> {recordId});
        Sobject currentSObject;
        String fileName = '';
        try {
            if(sObjects != null && sObjects.size() > 0){
                currentSObject = sObjects[0];
                fileName = fileWrapper.fileLabel + '_' + String.valueOf( currentSObject.get(fileWrapper.fieldAPIName) );
                List<ContentVersion> contentVersions = EM022_ContentDocument.getListByCreatedBy(UserInfo.getUserId());
                ContentVersion cv = contentVersions[0];
                cv.Title = fileName;
                update cv;
                fileWrapper.alreadyUploaded = true;
                fileWrapper.contentDocumentId = cv.ContentDocument.Id;
            }
            
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
        return fileWrapper;
    }
    @AuraEnabled
    public static void deleteContentDocument(String contentDocumentId){
        try {
            if(String.isNotBlank(contentDocumentId)){
                // Standard DML delete
                Database.delete(contentDocumentId);
            }
        } catch (Exception ex) {
            throw new AuraHandledException('Error deleting file: ' + ex.getMessage());
        }
    }
}