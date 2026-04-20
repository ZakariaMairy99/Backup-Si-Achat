/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 038 - Gestion de l'objet SupplierEntity__c
 */
public with sharing class DM038_SupplierEntity {
    private static String CLASS_NAME = 'DM038_SupplierEntity';    
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('SupplierEntity__c');

    /**
    * @author         : D&A TECHNOLOGIES
    * @date Création  : 
    * @description    : This method gets SupplierEntity__c by accountIds
    * @return         : List SupplierEntities
    */
    public static List<SupplierEntity__c> getListByAccIds(Set<Id> accIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListByAccIds', '[accIds] : '+accIds);
        
        List<SupplierEntity__c> suppEntList = new List<SupplierEntity__c>();
        if (accIds != null && accIds.size() > 0) {
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM SupplierEntity__c WHERE Supplier__c IN :accIds';
            suppEntList = new List<SupplierEntity__c>((List<SupplierEntity__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByAccIds', '[RESULTS] :' + suppEntList);
        return suppEntList;
    }
}