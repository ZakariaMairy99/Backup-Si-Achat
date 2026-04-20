/**
* @File Name        :  OrderFormReceptionsController
* @Description      :  Controller for Lightning component LTNG017_OrderFormReceptions.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
public with sharing class OrderFormReceptionsController{
    
    /**
    * @Description      :   This method returns list of receptions possible for facture (Statu : Accepté(é) and Facture : null).
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Modification Log :
    * 1.0       			 					D&A TECHNOLOGIES   creation
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static List<Reception__c> getPossibleReceptionsByOrderForm(Id orderFormId){

        Set<Id> ofIds = new Set<Id>{orderFormId};
        return EM006_Reception.getListByOfIdsByFilter(ofIds, 'Status__c = \'' + EM006_Reception.STATUS_VALIDE + '\' AND Invoice__c = null');

    }
}