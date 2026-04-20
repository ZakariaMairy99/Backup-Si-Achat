/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Datas Manager 001 - Gestion des Files sur l'objet ContentVersion && ContentDocumentLink .
*/
public with sharing class DM022_ContentDocument {
    // Class' name : DM022_ContentDocument
    private static String CLASS_NAME = 'DM022_ContentDocument';
    private static final String CONTENT_VERSION_ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('ContentVersion');
    private static final String CONTENT_DOC_LINK_ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('ContentDocumentLink');
    private static final String FILE_SETTINGS_ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('DA_UploadFile__mdt');

    
    
    /**
*  @author D&A TECHNOLOGIES
* @date Création 
* @description Method to get a list of ContentVersion by ids
* @param list of ContentVersion Id(s)
* @return List<ContentVersion> list of ContentVersions
*/
    public static List<ContentVersion> getListByIds(Set<Id> ContentVersionIds,String Name) {
        List<ContentVersion> ContvList = new List<ContentVersion>();
        
        if (ContentVersionIds != null && ContentVersionIds.size() > 0) {
            String fields = CONTENT_VERSION_ALL_FIELDS;
            Name =Name+'%';
            //Id, Title, ContentDocumentId,VersionNumber
            String soqlQuery = 'SELECT Id, Title, ContentDocumentId,VersionNumber FROM ContentVersion WHERE ContentDocumentId IN :ContentVersionIds And Title Like :Name';
            ContvList = new List<ContentVersion>((List<ContentVersion>)Database.query(soqlQuery));
        }
        return ContvList;
        
    }
    
    
    public static List<ContentVersion> getListById(Set<Id> ContentVersionIds) {
        List<ContentVersion> ContvList = new List<ContentVersion>();
        
        if (ContentVersionIds != null && ContentVersionIds.size() > 0) {
            String fields = CONTENT_VERSION_ALL_FIELDS;
           
            //Id, Title, ContentDocumentId,VersionNumber
            String soqlQuery = 'SELECT ' + fields+' FROM ContentVersion WHERE ContentDocumentId IN :ContentVersionIds ';
            ContvList = new List<ContentVersion>((List<ContentVersion>)Database.query(soqlQuery));
        }
        return ContvList;
        
    }
    
        /**
*  @author D&A TECHNOLOGIES
* @date Création 
* @description Method to get a list of ContentVersion by ids
* @param list of ContentVersion Id(s)
* @return List<ContentVersion> list of ContentVersions
*/
    public static List<ContentVersion> getListByIds(Set<Id> ContentVersionIds) {
        List<ContentVersion> ContvList = new List<ContentVersion>();
        
        if (ContentVersionIds != null && ContentVersionIds.size() > 0) {
            String fields = CONTENT_VERSION_ALL_FIELDS;
            String soqlQuery = 'SELECT Id,ContentDocumentId FROM ContentVersion WHERE ContentDocumentId IN :ContentVersionIds';
            ContvList = new List<ContentVersion>((List<ContentVersion>)Database.query(soqlQuery));
        }
        return ContvList;
        
    }
    
    /**
*  @author D&A TECHNOLOGIES
* @date Création 
* @description Method to get a list of ContentDocument by id
* @param list of ContentDocumentLink Id
* @return List<ContentDocumentLink> list of ContentDocumentLinks
**/
    public static List<ContentDocumentLink> getListContenDocumentLinkByIds(Id ContentDocumentLinkIds) {
        List<ContentDocumentLink> ContvList = new List<ContentDocumentLink>();
        
        if (ContentDocumentLinkIds != null) {
            String fields = CONTENT_DOC_LINK_ALL_FIELDS;
            String soqlQuery = 'Select Id, ContentDocumentId, LinkedEntityId, ContentDocument.Title From ContentDocumentLink WHERE LinkedEntityId =:ContentDocumentLinkIds';
            ContvList = new List<ContentDocumentLink>((List<ContentDocumentLink>)Database.query(soqlQuery));
        }
        return ContvList;
        
    }
/*  @author D&A TECHNOLOGIES
* @date Création 
* @description Method to get a list of DA_UploadFile__mdt by Objects
* @param list of DA_UploadFile__mdt Objects(s)
* @return List<DA_UploadFile__mdt> list of DA_UploadFile__mdt Metadata
**/
    public static List<DA_UploadFile__mdt> getMetadaFileUpload(String PayEnregistrement,String objectApiName,String profils){
        List<DA_UploadFile__mdt> ListMetadata=new List<DA_UploadFile__mdt>();
        if (PayEnregistrement != null && objectApiName !=null) {
            String profil ='%'+profils+'%';
            String soqlQuery = 'Select ' + FILE_SETTINGS_ALL_FIELDS + ' from DA_UploadFile__mdt where PaysDEnregistrement__c=:PayEnregistrement AND ObjectName__c =:objectApiName AND Profils__c Like: profil ORDER BY label__c';
            ListMetadata = new List<DA_UploadFile__mdt>((List<DA_UploadFile__mdt>)Database.query(soqlQuery));
        }
        return ListMetadata;
    }
    
/*  @author D&A TECHNOLOGIES
* @date Création
* @description Method to get a list of DA_UploadFile__mdt by Objects
* @param list of DA_UploadFile__mdt Objects(s)
* @return List<DA_UploadFile__mdt> list of DA_UploadFile__mdt Metadata
**/
    public static List<DA_UploadFile__mdt> getMetadaFileUploadByOBject(String objectApiName,String profils){
        List<DA_UploadFile__mdt> ListMetadata=new List<DA_UploadFile__mdt>();
        if (objectApiName !=null) {
            String profil ='%'+profils+'%';
            String PaysEnregitrements = DM022_ContentDocument.getUserCountry();
            String soqlQuery = 'Select id,Nom_de_fichier__c,MasterLabel,Label,label__c,PaysDEnregistrement__c  from DA_UploadFile__mdt where ObjectName__c =:objectApiName AND PaysDEnregistrement__c=:PaysEnregitrements AND Profils__c Like: profil ORDER BY label__c';
            ListMetadata = new List<DA_UploadFile__mdt>((List<DA_UploadFile__mdt>)Database.query(soqlQuery));
        }
        return ListMetadata;
    }
    
/*  @author D&A TECHNOLOGIES
* @date Création 
* @description Method to get a list of Profil connecte
* @param  Profil connecte(s)
* @return Profil Name
**/
    public static String getProfilName(){
        List<Profile> PROFILE = [SELECT Id, Name FROM Profile WHERE Id=:userinfo.getProfileId() LIMIT 1];
        return PROFILE[0].Name;
    }
    
/*  @author D&A TECHNOLOGIES
* @date CréatioN
* @description Method to get a list of Profil connecte
* @param  Profil connecte(s)
* @return Profil Name
**/
    public static String getUserCountry(){
        List<user> Users = [SELECT Id,Name,Country__c FROM user where Id=:UserInfo.getUserId() LIMIT 1];
        return Users[0].Country__c;
       
    }
    
    
            /**
*  @author D&A TECHNOLOGIES
* @date Création 
* @description Method to get a list of ContentVersion by CreatedById
* @param list of ContentVersion Id(s)
* @return List<ContentVersion> list of ContentVersions
*/
    public static List<ContentVersion> getListByCreatedBy(Id recordId){
        List<ContentVersion> ContvList = new List<ContentVersion>();
        
        if (recordId != null) {
            String fields = CONTENT_VERSION_ALL_FIELDS;
            String soqlQuery = 'SELECT Id,Title,CreatedDate, CreatedBy.Id, ContentDocument.Id, ContentDocumentId FROM ContentVersion where CreatedBy.Id =: recordId ORDER BY CreatedDate DESC';
            ContvList = new List<ContentVersion>((List<ContentVersion>)Database.query(soqlQuery));
        }
        return ContvList;
    }

    /**
    * @Description      :   get list of content document links by liked entity ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   linkedEntityIds => linked etity ids
    * @Return           :   List Content Document Links
    **/
    public static List<ContentDocumentLink> getListContenDocumentLinkByLinkedEntityIds(Set<Id> linkedEntityIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListContenDocumentLinkByLinkedEntityIds', '[linkedEntityIds] :' + linkedEntityIds);
        
        List<ContentDocumentLink> ContvList = new List<ContentDocumentLink>();
        
        if (linkedEntityIds != null && !linkedEntityIds.isEmpty()) {
            String fields = CONTENT_DOC_LINK_ALL_FIELDS;
            String soqlQuery = 'Select '+ fields + ' From ContentDocumentLink WHERE LinkedEntityId IN :linkedEntityIds';
            ContvList = new List<ContentDocumentLink>((List<ContentDocumentLink>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkByLinkedEntityIds', '[RESULT] :' + ContvList);
        return ContvList;

    }

    /**
    * @Description      :   get list content document links of scanned invoices.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   linkedEntityIds => linked etity ids
    * @Return           :   List Content Document Links
    **/
    public static List<ContentDocumentLink> getListContenDocumentLinkOfScannedInvoices(){
        PAD.debugLogBegin(CLASS_NAME, 'getListContenDocumentLinkOfScannedInvoices', '');
        
        List<ContentDocumentLink> ContvList = new List<ContentDocumentLink>();
        
        String fields = CONTENT_DOC_LINK_ALL_FIELDS;
        String scanedInvoiceRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.SCAN_INVOICE_RECORD_TYPE_DEV_NAME);
        String scannedStatus = EM012_Invoice.STATUS_SCANNED;

        String soqlQuery = 'SELECT ' + fields + ' From ContentDocumentLink WHERE LinkedEntityId IN (SELECT ID from Invoice__c ' +
                                                                                                    'WHERE RecordTypeId =:scanedInvoiceRecordTypeId AND Status__c = :scannedStatus)';
        ContvList = new List<ContentDocumentLink>((List<ContentDocumentLink>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkOfScannedInvoices', '[RESULT] :' + ContvList);
        return ContvList;

    }

    /**
    * @Description      :   get list content document links of scanned invoices.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   linkedEntityIds => linked etity ids
    * @Return           :   List Content Document Links
    **/
    public static List<ContentDocumentLink> getListContenDocumentLinkOfInvoicesToBeAssignedByCountries(Set<String> countries){
        PAD.debugLogBegin(CLASS_NAME, 'getListContenDocumentLinkOfInvoicesToBeAssignedByCountries', '[countries] : ' + countries);
        
        List<ContentDocumentLink> ContvList = new List<ContentDocumentLink>();
        
        String fields = CONTENT_DOC_LINK_ALL_FIELDS;
        String scanedInvoiceRecordTypeDevName = EM012_Invoice.SCAN_INVOICE_RECORD_TYPE_DEV_NAME;
        String enCoursCreation = EM012_Invoice.STATUS_EN_COURS_CREATION;

        String soqlQuery = 'SELECT ' + fields + ' From ContentDocumentLink WHERE LinkedEntityId IN (SELECT ID from Invoice__c ' +
                                                                                                    'WHERE Comptable__c = null AND RecordType.DeveloperName != :scanedInvoiceRecordTypeDevName AND Status__c = :enCoursCreation AND Country__c In :countries)';
        ContvList = new List<ContentDocumentLink>((List<ContentDocumentLink>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkOfInvoicesToBeAssignedByCountries', '[RESULT] :' + ContvList);
        return ContvList;
    }
    
    /**
    * @Description      :   get list content document links of scanned caisse invoices or fournisseur invoices.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   linkedEntityIds => linked etity ids
    * @Return           :   List Content Document Links
    **/
    public static List<ContentDocumentLink> getListContenDocumentLinkOfScannedInvoices(Boolean isCaisseInvoices){
        PAD.debugLogBegin(CLASS_NAME, 'getListContenDocumentLinkOfScannedCaisseInvoices', '');
        
        List<ContentDocumentLink> ContvList = new List<ContentDocumentLink>();
        
        String fields = CONTENT_DOC_LINK_ALL_FIELDS;
        String scanedInvoiceRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.SCAN_INVOICE_RECORD_TYPE_DEV_NAME);
        String scannedStatus = EM012_Invoice.STATUS_SCANNED;

        String soqlQuery = 'SELECT ' + fields + ' From ContentDocumentLink WHERE LinkedEntityId IN (SELECT ID from Invoice__c ' +
                                                                                                    'WHERE RecordTypeId =:scanedInvoiceRecordTypeId AND Status__c = :scannedStatus AND TECH_FactureCaisse__c = :isCaisseInvoices )';
        ContvList = new List<ContentDocumentLink>((List<ContentDocumentLink>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkOfScannedCaisseInvoices', '[RESULT] :' + ContvList);
        return ContvList;
    }
    /** 
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description : getList of contentVersion by Ids 
    */ 
    public static List<ContentVersion>  getListContentVersionByIds(Set<Id> ids){      
        List<ContentVersion> ContvList = new List<ContentVersion>();
        
        if (ids != null && ids.size() > 0) {
            String soqlQuery = 'SELECT Id, Title, ContentDocumentId,VersionNumber FROM ContentVersion WHERE Id IN :ids';
            ContvList = new List<ContentVersion>((List<ContentVersion>)Database.query(soqlQuery));
        }
        return ContvList;
    }
}