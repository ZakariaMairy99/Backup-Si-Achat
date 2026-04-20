public class EM022_ContentDocument {
    
    private static String CLASS_NAME = 'EM022_ContentDocument';
	
    /**
    * @Description      :   get list of content document links by liked entity ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             : 
    * @Param            :   linkedEntityIds => linked etity ids
    * @Return           :   List Content Document Links
    **/
    public static List<ContentDocumentLink> getListContenDocumentLinkByLinkedEntityIds(Set<Id> linkedEntityIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListContenDocumentLinkByLinkedEntityIds', '[linkedEntityIds] :' + linkedEntityIds);
        
        List<ContentDocumentLink> ContvList = DM022_ContentDocument.getListContenDocumentLinkByLinkedEntityIds(linkedEntityIds);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkByLinkedEntityIds', '[RESULT] :' + ContvList);
        return ContvList;
    }
    
    /**
    * @Description      :   get list content document links of invoices that need to be assigned.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   countries=> linked etity ids
    * @Return           :   List Content Document Links
    **/
    public static List<ContentDocumentLink> getListContenDocumentLinkOfInvoicesToBeAssignedByCountries(Set<String> countries){
        PAD.debugLogBegin(CLASS_NAME, 'getListContenDocumentLinkOfInvoicesToBeAssignedByCountries', '[countries] : ' + countries);
        
        List<ContentDocumentLink> ContvList = DM022_ContentDocument.getListContenDocumentLinkOfInvoicesToBeAssignedByCountries(countries);

        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkOfInvoicesToBeAssignedByCountries', '[RESULT] :' + ContvList);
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
        
        List<ContentDocumentLink> ContvList = DM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices();

        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkOfScannedInvoices', '[RESULT] :' + ContvList);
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
        
        List<ContentDocumentLink> ContvList = DM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices(isCaisseInvoices);

        PAD.debugLogEnd(CLASS_NAME, 'getListContenDocumentLinkOfScannedCaisseInvoices', '[RESULT] :' + ContvList);
        return ContvList;
    }
    
    public static List<ContentVersion> getListByCreatedBy(Id recordId){        
        return DM022_ContentDocument.getListByCreatedBy(recordId);
    }
    
    public static List<DA_UploadFile__mdt> getMetadaFileUpload(String payeEnregistrement,String objectApiName,String profils){
        return DM022_ContentDocument.getMetadaFileUpload(payeEnregistrement, objectApiName, profils);
    }
    
    public static List<ContentDocumentLink> getListContenDocumentLinkByIds(Id ContentDocumentLinkIds) {
        return DM022_ContentDocument.getListContenDocumentLinkByIds(ContentDocumentLinkIds);
    }
    
   /** 
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description : getList of contentVersion by Ids 
    */ 
    public static List<ContentVersion>  getListContentVersionByIds(Set<Id> ids){      
		return DM022_ContentDocument.getListContentVersionByIds(ids);
    }
}