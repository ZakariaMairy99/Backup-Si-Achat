/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class DM042_AttestationRegularite {
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('AttestationDeregularite__c');
    @AuraEnabled
    public static List<AttestationDeregularite__c> getListAttestationsActifByFournisseurId(String fournisseurId){
        date today = date.today();
        String fields = ALL_FIELDS;
        String querry = 'SELECT '+ fields + ' FROM AttestationDeregularite__c WHERE Fournisseur__c = \''+fournisseurId+'\' AND DateDebut__c <= :today AND dateFinFormula__c >= :today order by CreatedDate desc';
        return Database.query(querry);
    }
    /***
     * Get All Attestation de regularite : ToDelete
     */
    //CH02: Start
    @AuraEnabled
    public static AttestationDeregularite__c getLatestAttestationByFournisseurId(String fournisseurId){
        String fields = ALL_FIELDS;
        String querry = 'SELECT '+ fields + ' FROM AttestationDeregularite__c WHERE Fournisseur__c = \''+fournisseurId+'\' order by CreatedDate desc limit 1';
        List<AttestationDeregularite__c> result = Database.query(querry);
        if(result != null && result.size() > 0){
            return result[0];
        }
        return null;
    }

    //CH02: Start
    public static List<AttestationDeregularite__c> getListByAccIds(Set<Id> accIds) {
        PAD.debugLogBegin('DM042_AttestationRegularite', 'getListByAccIds', '[accIds] :' + accIds);
        
        List<AttestationDeregularite__c> AttestationList = new List<AttestationDeregularite__c>();
        
        if (accIds != null && accIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM AttestationDeregularite__c WHERE Fournisseur__r.Id  IN :accIds And EstEnRegularite__c = true';
            AttestationList = (List<AttestationDeregularite__c>)Database.query(soqlQuery);
        }
        
        PAD.debugLogEnd('DM042_AttestationRegularite', 'getListByAccIds', '[RESULTS Fournisseur en Regularite] :' + AttestationList);
        return AttestationList;     
    }
}