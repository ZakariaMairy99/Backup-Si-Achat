/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Datas Manager 002 - Gestion l'objet Purshase Order
*/
public with sharing class DM002_PurchaseOrder {

    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('PurchaseOrder__c');


    public static String getNameByRecordId(Id recordId){
        String sObjectName = ObjectUtils.getObjectApiNameById(recordId);
		return (String) Database.query(
        'select Name  from ' + sObjectName + ' where id = :recordId')[0].get('Name');
    }
        
    public static List<PurchaseOrder__c> getListByIds(Set<Id> poIds) {
                
        List<PurchaseOrder__c> poList = new List<PurchaseOrder__c>();

        if (poIds != null && poIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM PurchaseOrder__c WHERE Id IN :poIds';
            poList = new List<PurchaseOrder__c>((List<PurchaseOrder__c>)Database.query(soqlQuery));
        }

        return poList;
    }

    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification 
    * @description get total amount of ttc 
    */
    public static Decimal getTotalAmountTTC(Id recordId){
        Decimal totalTTC=0;
        PurchaseOrder__c po= [SELECT TotalCostTTC__c FROM  PurchaseOrder__c where Id =:recordId ];
            return po.TotalCostTTC__c ;
    }

    
    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description - permet d'avoir le RecordType en passant Id de l'enregistrement
      * @param  SobjectName - le nom de l'objet / recordId - Id de l'enregistrement
      * @return Id du RecordType
      */
      public static PurchaseOrder__c getRecordTypeByRecordId( Id recordId){
 
        String soqlQuery = 'SELECT Id , RecordTypeId , RecordType.Name   ,  RecordType.DeveloperName  FROM PurchaseOrder__c WHERE Id =:recordId LIMIT 1';
        return  (PurchaseOrder__c )Database.query(soqlQuery);

    }
    
    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description - get purchaseOrder with ProcessInstance Id
      * @param  SobjectName -  Map<Id, PurchaseOrder__c>  , PurchaseOrderMap with purchaseOrder Id
      */
      public static List<PurchaseOrder__c> getListWithProcessInstanceId(  Map<Id, PurchaseOrder__c> rejectedStatements ){
 
        return [SELECT (SELECT ID  FROM ProcessInstances ORDER BY CreatedDate DESC LIMIT 1)
                FROM PurchaseOrder__c WHERE ID IN :rejectedStatements.keySet()];

    }
    
 


       

}