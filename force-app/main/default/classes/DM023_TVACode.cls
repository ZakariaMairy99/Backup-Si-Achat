public with sharing class DM023_TVACode {
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('FournisseurCaisseSettings__mdt');
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @description Handle Before Insert - Update TVAAmount
*/
    public static List<VATCode__c> getListById(Set<Id> codeIds){
        return [ SELECT  Id, VAT__c from VATCode__c where Id=:codeIds];
    }
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @description get default VATCode by name
*/
    public static List<VATCode__c> getDefaultVATCode(  List<String> entityCountryList ,Set<Id>  entities){
        return [ SELECT  Id, VAT__c , Entity__c from VATCode__c where Entity__r.Pays__c IN:entityCountryList
        and Entity__c IN :entities and VAT__c=0 LIMIT 1];
    }
}