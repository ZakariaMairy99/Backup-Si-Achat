/**
* @File Name        :  DM036_CostCenter
* @Description      :  Entity Manager 036 : Gestion de l'objet CostCenter__c.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Entity Manager
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public with sharing class EM036_CostCenter {

    private static String CLASS_NAME = 'EM036_CostCenter';


    /**
    * @Description      :   This method returns map of cost center by ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   costCenterIds => set of Cost Center Id(s)
    * @Return           :   Map<Id,CostCenter__c> Map of cost center by ids
    * @Modification Log :
    * 1.0       			 					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static Map<Id, CostCenter__c> getMapByIds(Set<Id> costCenterIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[costCenterIds] :' + costCenterIds);
        
        Map<Id, CostCenter__c> costCenterMap = new Map<Id, CostCenter__c>( DM036_CostCenter.getListByIds(costCenterIds) );
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + costCenterMap);
        return costCenterMap;
    }
}