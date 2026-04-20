/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
public with sharing class DM007_ReceptionLine {

    private static String CLASS_NAME = 'DM007_ReceptionLine';   
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('ReceptionLine__c');

    
    public static List<ReceptionLine__c> getListByReceptionIds(Set<Id> receptionIds) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByReceptionIds', '[receptionIds] :' + receptionIds);    
        List<ReceptionLine__c> recpLinesList = new List<ReceptionLine__c>();
        if (receptionIds != null && receptionIds.size() > 0) {
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ',PurchasingLine__r.Quantity__c,PurchasingLine__r.QuantityReceived__c, '+
                               'PurchasingLine__r.TTCAmount__c, PurchasingLine__r.TTcAmmountReceived__c '+
                               'FROM ReceptionLine__c WHERE Reception__c IN :receptionIds';
            recpLinesList = new List<ReceptionLine__c>((List<ReceptionLine__c>)Database.query(soqlQuery));
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByReceptionIds', '[RESULTS] :' + recpLinesList);

        return recpLinesList;
    }
}