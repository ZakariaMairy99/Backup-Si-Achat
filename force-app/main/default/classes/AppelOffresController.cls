public with sharing class AppelOffresController {
    @AuraEnabled(cacheable=true)
    public static Appel_Offres__c getAppelOffres(Id recordId){
        if(recordId == null) return null;
        return [SELECT Id, Name, Description__c, Date_Limite_Reponse__c, Files_to_Display__c, Category__c, Date_Publication__c, TECH_IsParametrized__c, TECH_CurrentStepConfigAo__c, TECH_ConfigAO__c, Phase_Actuelle_Comite__c FROM Appel_Offres__c WHERE Id = :recordId LIMIT 1];
    }

    @AuraEnabled
    public static Appel_Offres__c saveAppelOffres(Id recordId, String description, Datetime dateLimite){
        if(recordId == null) {
            throw new AuraHandledException('RecordId is required');
        }
        Appel_Offres__c ao = new Appel_Offres__c(Id = recordId);
        ao.Description__c = description;
        ao.Date_Limite_Reponse__c = dateLimite;
        try{
            update ao;
            return [SELECT Id, Name, Description__c, Date_Limite_Reponse__c FROM Appel_Offres__c WHERE Id = :recordId LIMIT 1];
        } catch(Exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }
}