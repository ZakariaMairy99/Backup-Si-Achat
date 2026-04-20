/**
* @File Name        :  SM027_Rollback
* @Description      :  Service Manager 027 : Rollback and Cancel logic
**/
public with sharing class SM027_Rollback {
    
    // Existing method (Reset to Draft)
    public static boolean getobjectRolledBacked(Id recordId) {
        SObject rolledBack = DM000_sObjectDescriber.getobjectRolledBacked(recordId);
 
        if(rolledBack.get('Status__c') == EM008_Contract.APPROAVAL_STATUS_APPROVED || 
           rolledBack.get('Status__c') == EM008_Contract.APPROAVAL_STATUS_BEING_APPROVED || 
           rolledBack.get('Status__c') == EM001_Account.STATUS_REJECTED ){
            
            rolledBack.put('Status__c', EM008_Contract.APPROAVAL_STATUS_BEING_CREATED);
            rolledBack.put('TECH_ApprovalsID__c', '');
            rolledBack.put('TECH_ApprovalProcessSteps__c', '');
            ObjectUtils.upsertByPassingValidation(rolledBack);
            return true;
        }
        else { 
            return false; 
        }  
    }

    // -------------------------------------------------------------------------
    // NEW METHOD: Handles the Cancellation
    // -------------------------------------------------------------------------
    public static void cancelObject(Id recordId, String comment) {
        // 1. Get the record using your existing Describe utility
        SObject recordToCancel = DM000_sObjectDescriber.getobjectRolledBacked(recordId);
        
        // 2. Set the Status to Cancelled
        // IMPORTANT: Replace 'Annulée' with EM008_Contract.STATUS_CANCELLED if you have it
        recordToCancel.put('Status__c', 'Annulé(e)'); 
        
        // 3. (Optional) Save the comment field if you have one
        // Check if your object has a field like 'Cancellation_Reason__c' or 'Comment__c'
        // if(ObjectUtils.hasField(recordToCancel, 'Cancellation_Reason__c')) {
        //     recordToCancel.put('Cancellation_Reason__c', comment);
        // }

        // 4. Update the record bypassing validation rules (if required)
        ObjectUtils.upsertByPassingValidation(recordToCancel);
    }
}