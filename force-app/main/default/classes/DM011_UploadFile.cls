public class DM011_UploadFile {
    private static String CLASS_NAME = 'DM011_UploadFile';
    public static List<ContentVersion> getListByName(Id idParent ,String Name) {
        List<ContentVersion> Documents_parType=new List<ContentVersion>();
        PAD.debugLogBegin(CLASS_NAME, 'getListByName', '[idParent,Name] :' + idParent+' '+Name);
        
        
        list<id> lstConDocs = new list<id>();
        for(ContentDocumentLink cntLink : [Select Id, ContentDocumentId From ContentDocumentLink Where LinkedEntityId =:idParent]) {
            lstConDocs.add(cntLink.ContentDocumentId);
        }
        if(!lstConDocs.isEmpty() && lstConDocs!=null) {
            String soqlQuery = 'SELECT Id,Title,ContentDocumentId,VersionNumber FROM ContentVersion WHERE ContentDocumentId IN :lstConDocs and Title like \'%'+Name+'%\'';
            Documents_parType = (List<ContentVersion>)Database.query(soqlQuery);
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByName', '[RESULTS] :' + Documents_parType);
        return Documents_parType;
        
    }
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 17/07/2020
     * @date Modification
     * @description
     */
    public static List<ContentVersion> getListByLinkedEntityId(Id parentId) {
        List<ContentVersion> Documents_parType=new List<ContentVersion>();
        PAD.debugLogBegin(CLASS_NAME, 'getListByLinkedEntityIds', '[parentId] :' + parentId);
        
        
        list<id> lstConDocs = new list<id>();//il se peut que ContentDocumentId se repete dans plusieurs ContentVersion c'est pour cela qu'on a mis "list" au lieu de "set"
        for(ContentDocumentLink cntLink : [Select Id, ContentDocumentId From ContentDocumentLink Where LinkedEntityId =:parentId]) {
            lstConDocs.add(cntLink.ContentDocumentId);
        }
        if(!lstConDocs.isEmpty() && lstConDocs!=null) {
            String soqlQuery = 'SELECT Id,Title,ContentDocumentId,VersionNumber FROM ContentVersion WHERE ContentDocumentId IN :lstConDocs ';
            Documents_parType = (List<ContentVersion>)Database.query(soqlQuery);
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByLinkedEntityIds', '[RESULTS] :' + Documents_parType);
        return Documents_parType;
        
    }
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description 
     */
    public static List<ContentVersion> getListDevisById(Id parentId) {
        List<ContentVersion> Documents_parType=new List<ContentVersion>();
        PAD.debugLogBegin(CLASS_NAME, 'getListByLinkedEntityIds', '[parentId] :' + parentId);
        
        
        list<id> lstConDocs = new list<id>();//il se peut que ContentDocumentId se repete dans plusieurs ContentVersion c'est pour cela qu'on a mis "list" au lieu de "set"
        for(ContentDocumentLink cntLink : [Select Id, ContentDocumentId From ContentDocumentLink Where LinkedEntityId =:parentId]) {
            lstConDocs.add(cntLink.ContentDocumentId);
        }
        if(!lstConDocs.isEmpty() && lstConDocs!=null) {
            String soqlQuery = 'SELECT Id,Title,ContentDocumentId,VersionNumber FROM ContentVersion WHERE ContentDocumentId IN :lstConDocs  and Title like \'%Devis%\'';
            Documents_parType = (List<ContentVersion>)Database.query(soqlQuery);
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByLinkedEntityIds', '[RESULTS] :' + Documents_parType);
        return Documents_parType;
        
    }
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description 
     */
    public static List<ContentVersion> getListJustificationDerogationById(Id parentId) {
        List<ContentVersion> Documents_parType=new List<ContentVersion>();
        PAD.debugLogBegin(CLASS_NAME, 'getListByLinkedEntityIds', '[parentId] :' + parentId);
        
        
        list<id> lstConDocs = new list<id>();//il se peut que ContentDocumentId se repete dans plusieurs ContentVersion c'est pour cela qu'on a mis "list" au lieu de "set"
        for(ContentDocumentLink cntLink : [Select Id, ContentDocumentId From ContentDocumentLink Where LinkedEntityId =:parentId]) {
            lstConDocs.add(cntLink.ContentDocumentId);
        }
        if(!lstConDocs.isEmpty() && lstConDocs!=null) {
            String soqlQuery = 'SELECT Id,Title,ContentDocumentId,VersionNumber FROM ContentVersion WHERE ContentDocumentId IN :lstConDocs  and Title like \'%Justificatif de dérogation%\'';
            Documents_parType = (List<ContentVersion>)Database.query(soqlQuery);
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByLinkedEntityIds', '[RESULTS] :' + Documents_parType);
        return Documents_parType;
        
    }
}