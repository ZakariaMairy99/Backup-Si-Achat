public with sharing class AO_ConfiguratorController {

    private static Boolean isReadOnlyMode(Appel_Offres__c record) {
        if (record == null) {
            return false;
        }
        String status = (String) record.get('Status__c');
        String approval = (String) record.get('TECH_ApprovalProcessSteps__c');
        return status == 'Publié' && approval != null && approval.contains('"processStatus":"Approuvé(e)"');
    }
    
    @AuraEnabled
    public static Appel_Offres__c getAOData(Id recordId) {
        if (!Schema.sObjectType.Appel_Offres__c.isAccessible()) {
            throw new AuraHandledException('Acces refuse a Appel_Offres__c.');
        }

        Appel_Offres__c record = [SELECT Id, AO_Process_Step__c, RecordTypeId, RecordType.Name, RecordType.DeveloperName,
                 Description__c, Category__c, Date_Limite_Reponse__c, Status__c, TECH_ApprovalProcessSteps__c
                                  FROM Appel_Offres__c WHERE Id = :recordId LIMIT 1];
        if (record.AO_Process_Step__c != null) {
            Schema.DescribeFieldResult d = Appel_Offres__c.AO_Process_Step__c.getDescribe();
            String apiValue;
            
            for (Schema.PicklistEntry pe : d.getPicklistValues()) {
                if (pe.getLabel().equalsIgnoreCase(record.AO_Process_Step__c)) {
                    apiValue = pe.getValue();
                    break;
                }
            }

            // Found label: convert stored value to API value once.
            if (apiValue != null && apiValue != record.AO_Process_Step__c) {
                if (!Schema.sObjectType.Appel_Offres__c.isUpdateable()) {
                    throw new AuraHandledException('Mise a jour non autorisee sur Appel_Offres__c.');
                }
                record.AO_Process_Step__c = apiValue;
                update record;
            }
        }
        
        return record;
    }

    @AuraEnabled
    public static void updateStep(Id recordId, String newStep) {
        try {
            if (!Schema.sObjectType.Appel_Offres__c.isAccessible()) {
                throw new AuraHandledException('Acces refuse a Appel_Offres__c.');
            }
            if (!Schema.sObjectType.Appel_Offres__c.isUpdateable()) {
                throw new AuraHandledException('Mise a jour non autorisee sur Appel_Offres__c.');
            }

            Appel_Offres__c existing = [SELECT Id, Status__c, TECH_ApprovalProcessSteps__c
                                        FROM Appel_Offres__c
                                        WHERE Id = :recordId
                                        LIMIT 1];

            if (isReadOnlyMode(existing)) {
                throw new AuraHandledException('Cet AO est approuve et publie. Modifications desactivees.');
            }

            // Business rule: first step is persisted as empty value
            if (String.isBlank(newStep)) {
                update new Appel_Offres__c(Id = recordId, AO_Process_Step__c = null);
                return;
            }

            // Validate that newStep is a valid picklist value
            Schema.DescribeFieldResult d = Appel_Offres__c.AO_Process_Step__c.getDescribe();
            List<String> validValues = new List<String>();
            for (Schema.PicklistEntry pe : d.getPicklistValues()) {
                validValues.add(pe.getValue());
            }
            
            // Determine the value to set
            String valueToSet = newStep;
            if (!validValues.contains(newStep)) {
                // If newStep is invalid, use first valid value as fallback
                if (validValues.size() > 0) {
                    valueToSet = validValues.get(0);
                } else {
                    throw new AuraHandledException('No valid step values available');
                }
            }
            
            update new Appel_Offres__c(Id = recordId, AO_Process_Step__c = valueToSet);
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    @AuraEnabled
    public static void updateAODetails(Id recordId, String description, String category, Datetime dateLimiteReponse) {
        try {
            if (!Schema.sObjectType.Appel_Offres__c.isAccessible()) {
                throw new AuraHandledException('Acces refuse a Appel_Offres__c.');
            }
            if (!Schema.sObjectType.Appel_Offres__c.isUpdateable()) {
                throw new AuraHandledException('Mise a jour non autorisee sur Appel_Offres__c.');
            }

            Appel_Offres__c existing = [SELECT Id, Status__c, TECH_ApprovalProcessSteps__c
                                        FROM Appel_Offres__c
                                        WHERE Id = :recordId
                                        LIMIT 1];

            if (isReadOnlyMode(existing)) {
                throw new AuraHandledException('Cet AO est approuve et publie. Modifications desactivees.');
            }

            Appel_Offres__c updateAO = new Appel_Offres__c(Id = recordId);
            updateAO.Description__c = description;
            updateAO.Category__c = category;
            updateAO.Date_Limite_Reponse__c = dateLimiteReponse;
            update updateAO;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    @AuraEnabled
    public static List<Map<String, String>> getCategoryPicklistValues() {
        Schema.DescribeFieldResult d = Appel_Offres__c.Category__c.getDescribe();
        List<Map<String, String>> results = new List<Map<String, String>>();
        for (Schema.PicklistEntry pe : d.getPicklistValues()) {
            Map<String, String> m = new Map<String, String>();
            m.put('value', pe.getValue());
            m.put('label', pe.getLabel());
            results.add(m);
        }
        return results;
    }

    @AuraEnabled
    public static List<Map<String, String>> getStepPicklistValues() {
        Schema.DescribeFieldResult d = Appel_Offres__c.AO_Process_Step__c.getDescribe();
        List<Map<String, String>> results = new List<Map<String, String>>();
        for (Schema.PicklistEntry pe : d.getPicklistValues()) {
            Map<String, String> m = new Map<String, String>();
            m.put('value', pe.getValue());
            m.put('label', pe.getLabel());
            results.add(m);
        }
        return results;
    }
}