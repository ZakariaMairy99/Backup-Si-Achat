/**
* @File Name        :  DM036_CostCenter
* @Description      :  Data Manager 036 : Gestion des requêtes sur l'objet CostCenter__c.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Data Manager
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class DM036_CostCenter {

    private static String CLASS_NAME = 'DM036_CostCenter';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('CostCenter__c');

    /**
    * @Description      :   This method returns list of cost center by ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   costCenterIds => set of Cost Center Id(s)
    * @Return           :   List<CostCenter__c> list of cost center
    * @Modification Log :
   
    * -------------------------------------------------------------------------------------
    **/
    public static List<CostCenter__c> getListByIds(Set<Id> costCenterIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[costCenterIds] :' + costCenterIds);
        
        List<CostCenter__c> costCenterList = new List<CostCenter__c>();
        
        if (costCenterIds != null && costCenterIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM CostCenter__c WHERE Id IN :costCenterIds';
            costCenterList = new List<CostCenter__c>((List<CostCenter__c>)Database.query(soqlQuery));
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + costCenterList);
        return costCenterList;
    }
}