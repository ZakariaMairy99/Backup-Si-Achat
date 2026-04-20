public with sharing class AOWorkflowGuideController {

    @AuraEnabled(cacheable=true)
    public static List<AO_Workflow_Step__mdt> getWorkflowSteps(
        String sObjectName,
        String recordTypeDevName
    ) {
        System.debug('[Guide] sObjectName recu: ' + sObjectName);
        System.debug('[Guide] recordTypeDevName recu: ' + recordTypeDevName);

        // Cas 1 : sObjectName non fourni -> retour vide (wire pas encore prêt)
        if (String.isBlank(sObjectName)) {
            return new List<AO_Workflow_Step__mdt>();
        }

        List<AO_Workflow_Step__mdt> results;

        // Cas 2 : recordTypeDevName fourni -> filtre strict + fallback null
        if (String.isNotBlank(recordTypeDevName)) {
            results = [
                SELECT  Step_Label__c,
                        Step_API_Name__c,
                        Step_Description__c,
                        Step_Order__c,
                        Is_Last_Step__c,
                        Required_Fields__c,
                        SObject_API_Name__c,
                        Record_Type_Name__c
                FROM    AO_Workflow_Step__mdt
                WHERE   Is_Active__c = true
                AND     SObject_API_Name__c = :sObjectName
                AND     (Record_Type_Name__c = :recordTypeDevName
                         OR Record_Type_Name__c = null
                         OR Record_Type_Name__c = '')
                ORDER BY Step_Order__c ASC
            ];
        } else {
            // Cas 3 : pas de record type -> on prend tout pour ce sObject
            results = [
                SELECT  Step_Label__c,
                        Step_API_Name__c,
                        Step_Description__c,
                        Step_Order__c,
                        Is_Last_Step__c,
                        Required_Fields__c,
                        SObject_API_Name__c,
                        Record_Type_Name__c
                FROM    AO_Workflow_Step__mdt
                WHERE   Is_Active__c = true
                AND     SObject_API_Name__c = :sObjectName
                ORDER BY Step_Order__c ASC
            ];
        }

        System.debug('[Guide] Steps trouves: ' + results.size());
        return results;
    }
}