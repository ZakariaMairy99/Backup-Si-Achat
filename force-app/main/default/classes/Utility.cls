/*public class Utility {
    
    public static ContentVersion saveVFPageToDocument(string recordId,String vfPageName,String savedFileName){

        Integer version;
        String keyCode  = recordId.subString(0,3);
        String sObjectName;
        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        for(Schema.SObjectType objectInstance : globalDescribe.values())
        {
            if(objectInstance.getDescribe().getKeyPrefix() == keyCode)
            {
                sObjectName= objectInstance.getDescribe().getName();
            }
        }
        sobject record = Database.query('SELECT Name FROM ' + sObjectName  +' WHERE '+ 'Id=\'' + recordId + '\'');
        PageReference vfPage = new PageReference('/apex/' + vfPageName);
        vfPage.getParameters().put('id',recordId);

        list<ContentDocumentLink> contentVersionLinks = [select LinkedEntityId,ContentDocumentId,ContentDocument.Title 
                                              from ContentDocumentLink where
                                              LinkedEntityId =:recordId and ContentDocument.Title like: '%'+ savedFileName +'%' LIMIT 1];
        
        if(contentVersionLinks.isEmpty()){
            version = 1;
        }
        else{
            version = [select ContentDocumentId from contentVersion where ContentDocumentId=:contentVersionLinks[0].ContentDocumentId].size()+1;
        }
        ContentVersion contentVersion = new ContentVersion();

        contentVersion.PathOnClient = record.get('Name') + '_' + savedFileName + '_V' + version + '.pdf';
        contentVersion.Title = record.get('Name') + '_' + savedFileName + '_V' + version + '.pdf';

        if(Test.isRunningTest()){
            contentVersion.VersionData = Blob.valueOf('UNIT.TEST');
        }else{
            contentVersion.VersionData = (Blob) vfPage.getContent();
        }
        

        if(!contentVersionLinks.isEmpty()){
            contentVersion.ContentDocumentId= contentVersionLinks[0].ContentDocumentId;
        }
        insert contentVersion;
        
        if(contentVersionLinks.isEmpty()){
            ContentDocumentLink cl = new ContentDocumentLink(LinkedEntityId =recordId,
                                                             ContentDocumentId =[select ContentDocumentId from ContentVersion where id=:contentVersion.Id ][0].ContentDocumentId ,ShareType = 'I');
            insert cl;
        } 
        return contentVersion;
    }

    public static Boolean validateEmail(String email) {

        Boolean res = true;

        String emailRegex = '^[a-zA-Z0-9._|\\\\%#~`=?&/$^*!}{+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,4}$';
        Pattern MyPattern = Pattern.compile(emailRegex);
        Matcher MyMatcher = MyPattern.matcher(email);
    
        if (!MyMatcher.matches()) 
            res = false;
        return res;	
    }
    public static SObject GetSobject(String objectParent,Id recordId){
        String ALL_FIELDSParent = DM000_sObjectDescriber.constructFieldListForQueryFrom(objectParent);
        String fields = ALL_FIELDSParent;
        String soqlQuery = 'SELECT ' + fields + ' FROM ' + objectParent + ' WHERE Id =:recordId LIMIT 1';
        SObject obj =  Database.query(soqlQuery);
       return obj;
   }
}*/
/**
 * @description Utility class for File Generation - Works for Guest & Internal Users
 */
public without sharing class Utility {
    
    public static ContentVersion saveVFPageToDocument(String recordId, String vfPageName, String savedFileName){
        Integer version;
        
        // 1. Get the Record and the CREATOR (CreatedById exists on Master-Detail too!)
        Id myId = Id.valueOf(recordId);
        String sObjectName = myId.getSObjectType().getDescribe().getName();

        // We query CreatedById instead of OwnerId to be safe for Master-Detail objects (like OrderForm)
        String query = 'SELECT Name, CreatedById FROM ' + sObjectName + ' WHERE Id = :recordId LIMIT 1';
        List<SObject> records = Database.query(query);
        
        if(records.isEmpty()) return null;
        
        SObject record = records[0];
        // Assign file to the person who triggered the creation (or the original creator)
        Id fileOwnerId = (Id)record.get('CreatedById'); 

        PageReference vfPage = new PageReference('/apex/' + vfPageName);
        vfPage.getParameters().put('id', recordId);

        List<ContentDocumentLink> contentVersionLinks = [SELECT ContentDocumentId 
                                                         FROM ContentDocumentLink 
                                                         WHERE LinkedEntityId = :recordId 
                                                         AND ContentDocument.Title LIKE :('%' + savedFileName + '%') 
                                                         LIMIT 1];
        
        if(contentVersionLinks.isEmpty()){
            version = 1;
        } else {
            version = [SELECT count() FROM ContentVersion WHERE ContentDocumentId = :contentVersionLinks[0].ContentDocumentId] + 1;
        }

        ContentVersion cv = new ContentVersion();
        String fileName = record.get('Name') + '_' + savedFileName + '_V' + version + '.pdf';
        cv.PathOnClient = fileName;
        cv.Title = fileName;
        
        // SECURITY FIX: Assign owner to a real user so Guest Users can create files
        cv.OwnerId = fileOwnerId;

        if(Test.isRunningTest()){
            cv.VersionData = Blob.valueOf('UNIT.TEST');
        } else {
            try {
                cv.VersionData = vfPage.getContentAsPDF(); 
            } catch (Exception e) {
                cv.VersionData = Blob.valueOf('Error: ' + e.getMessage());
            }
        }

        if(!contentVersionLinks.isEmpty()){
            cv.ContentDocumentId = contentVersionLinks[0].ContentDocumentId;
        }
        
        insert cv;
        
        if(contentVersionLinks.isEmpty()){
            Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
            ContentDocumentLink cl = new ContentDocumentLink(
                LinkedEntityId = recordId,
                ContentDocumentId = conDocId,
                ShareType = 'I',
                Visibility = 'AllUsers' // Important for visibility
            );
            insert cl;
        } 
        return cv;
    }

    public static Boolean validateEmail(String email) {
        if (String.isBlank(email)) return false;
        String emailRegex = '^[a-zA-Z0-9._|\\\\%#~`=?&/$^*!}{+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,4}$';
        Pattern MyPattern = Pattern.compile(emailRegex);
        Matcher MyMatcher = MyPattern.matcher(email);
        return MyMatcher.matches();
    }

    public static SObject GetSobject(String objectParent, Id recordId){
        // Safe dynamic query
        String ALL_FIELDSParent = DM000_sObjectDescriber.constructFieldListForQueryFrom(objectParent);
        String soqlQuery = 'SELECT ' + ALL_FIELDSParent + ' FROM ' + objectParent + ' WHERE Id = :recordId LIMIT 1';
        List<SObject> results = Database.query(soqlQuery);
        return results.isEmpty() ? null : results[0];
    }
}