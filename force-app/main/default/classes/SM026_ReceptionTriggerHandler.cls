/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
public with sharing class SM026_ReceptionTriggerHandler {

    private static String CLASS_NAME = 'SM026_ReceptionTriggerHandler';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description  Une fois la reception est validée ,on augmente le "TECH_AmountToBePaid__c" Dans le BC associé
     *               ET on regarde aussi si le montant "TECH_AmountToBePaid__c" est 'superieur ou egale' au montant ttc de la facture ("BaseBonCommande" , "Validé" et "En attente de reception") liée à ce BC 
     *                  ==> Si oui, on réduit le montant "TECH_AmountToBePaid__c" et on change le statut SAP vers "À envoyer à SAP"  
     */
    public static void handleAfterUpdate(List<Reception__c> listRecp,map<Id,Reception__c> oldMap){
		PAD.debugLogBegin(CLASS_NAME, 'handleAfterUpdate', '[listRecp] :' + listRecp+ ' [oldMap] :' + oldMap);

        Set<Id> setOrderFormIds = new Set<Id>();
        List<Reception__c> validatedRecps = new List<Reception__c>(); 
         
        for ( Reception__c newRec : listRecp ) {
            Reception__c oldReception = oldMap.get(newRec.Id);

            if (newRec.Status__c != oldReception.Status__c && newRec.Status__c == EM006_Reception.STATUS_VALIDE) {
                setOrderFormIds.add(newRec.OrderForm__c);   
                validatedRecps.add(newRec);
            }
        }

        //Augmenter le TECH_AmountToBePaid__c dans le BC lie aux receptions validées
        if(setOrderFormIds.size() > 0){
            Map<Id,OrderForm__c> mapOfByOfId = new Map<Id,OrderForm__c>(EM005_OrderForm.getListByIds(setOrderFormIds)); 
            List<SObject> recordsToUpdate = new List<SObject>();

            for(Reception__c recp : validatedRecps){
                if(mapOfByOfId.get(recp.OrderForm__c) != null){
                    if(mapOfByOfId.get(recp.OrderForm__c).TECH_AmountToBePaid__c != null){
                        mapOfByOfId.get(recp.OrderForm__c).TECH_AmountToBePaid__c += recp.AmountTTCReceived__c; 
                    }else{
                        mapOfByOfId.get(recp.OrderForm__c).TECH_AmountToBePaid__c = recp.AmountTTCReceived__c; 
                    }
                }
            }
            
            //get La liste des factures "BaseBonCommande" , "Validé" et "En attente de reception" orderBy "LastModified"
            String filter = 'Status__c= \''+EM012_Invoice.STATUS_VALIDEE+'\''+' AND RecordTypeId =\''+EM012_Invoice.RT_BasicInvoiceOrderForm+'\''+
                            ' AND TECH_StatusSentToSAP__c= \''+EM012_Invoice.STATUS_SAP_WAIT_RECEPTION+'\''+' ORDER BY LastModifiedDate ASC';
            
            for(Invoice__c inv : EM012_Invoice.getFiltredBCInvoices(setOrderFormIds,filter) ){
                OrderForm__c orderForm = mapOfByOfId.get(inv.OrderForm__c);
                if(orderForm != null && orderForm.TECH_AmountToBePaid__c != null && inv.TotalAmountTTC__c <= orderForm.TECH_AmountToBePaid__c){
                    mapOfByOfId.get(inv.OrderForm__c).TECH_AmountToBePaid__c -= inv.TotalAmountTTC__c;
                    inv.TECH_StatusSentToSAP__c = EM012_Invoice.STATUS_SAP_TO_SEND ;
                    recordsToUpdate.add(inv);
                }
            }

            recordsToUpdate.addAll(mapOfByOfId.values());
            ObjectUtils.updateByPassingValidation(recordsToUpdate);
        }

        PAD.debugLogEnd(CLASS_NAME, 'handleAfterUpdate', '');        
    }
}