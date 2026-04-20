/**
* @File Name        :  RollbackController
* @Description      :  Controller for Rollback and Cancellation actions
**/
public with sharing class RollbackController {
    
    @AuraEnabled
    public static boolean getobjectback (Id recordId ) {
        return SM027_Rollback.getobjectRolledBacked(recordId);   
    }

    @AuraEnabled
    public static void resendPostItem (Id recordId ) {
        String sObjectName = ObjectUtils.getObjectApiNameById(recordId);
        SObject postItem = ObjectUtils.getRecordById(sObjectName, 'TECH_StatusSentToSAP__c', new Set<Id>{recordId}).get(0);
        String currentStatus = (String)postItem.get('TECH_StatusSentToSAP__c');
        if( currentStatus == EM012_Invoice.STATUS_SAP_SENDED ){
            postItem.put('TECH_StatusSentToSAP__c',EM012_Invoice.STATUS_SAP_TO_SEND);
            ObjectUtils.updateByPassingValidation(postItem);
        }
    }

    // -------------------------------------------------------------------------
    // NEW METHOD: This was missing and causing the button to freeze
    // -------------------------------------------------------------------------
    @AuraEnabled
    public static void recordCanceled(String recordId, String comment) { 
        try {
            // Call the service manager to handle the logic
            SM027_Rollback.cancelObject(recordId, comment);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}