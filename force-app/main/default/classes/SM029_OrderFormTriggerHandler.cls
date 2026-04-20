/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description OrderForm trigger handler
 */
public with sharing class SM029_OrderFormTriggerHandler {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description update orderform status when IsPaid__c is true
     */
    public static void handleBeforeUpdate(List<OrderForm__c> newOF, Map<Id, OrderForm__c> oldMap){
        List<OrderForm__c> orderFormListToUpdateStatus = new List<OrderForm__c>();
        for(OrderForm__c  bonCommande : newOF){
            if(bonCommande.RecordTypeId == EM005_OrderForm.RT_BON_COMMANDE_CAISSE && bonCommande.IsPaid__c != oldMap.get(bonCommande.Id).IsPaid__c )
                {
                    if(bonCommande.IsPaid__c == true){
                        bonCommande.Status__c = EM005_OrderForm.STATUS_PAID;
                    }


                }


        }
    }
}