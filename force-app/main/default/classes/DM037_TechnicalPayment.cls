/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 037 - Gestion de l'objet TechnicalPayment
 */
public with sharing class DM037_TechnicalPayment {

    private static String CLASS_NAME = 'DM037_TechnicalPayment';    
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('TechnicalPayment__c');
        

    /**
    * @author         : D&A TECHNOLOGIES
    * @date Création  : 
    * @description    : This method gets TechnicalPayments by filter
    * @param String   : soql filter after " WHERE " 
    * @return         : List des paiements techniques 
    */
    public static List<TechnicalPayment__c> getListByFilters(String filter){
        PAD.debugLogBegin(CLASS_NAME, 'getListByFilters', '[Filters] : '+filter);
        List<TechnicalPayment__c> techPmntList = new List<TechnicalPayment__c>();
        if( filter != null && filter != '' ){
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ',PurchaseFamilyCode__r.GeneralLedger__c,CostCenter__r.CostCenterCode__c,TVACode__r.VATCodeNumber__c,TVACode__r.AutoLiquidation__c,'+
                'Supplier__r.Gender__c,Supplier__r.Name,Supplier__r.OtherName__c,Supplier__r.BillingStreet,Supplier__r.BillingCity,'+
                'Supplier__r.BillingPostalCode,Supplier__r.Country__c,Supplier__r.Billingstate,Supplier__r.IBANCode__c,Supplier__r.RecordTypeId,Supplier__r.BillingCountryCode__c,'+
                'Supplier__r.BankKey__c,Supplier__r.ControlKey__c,Supplier__r.AccountNumber__c,Supplier__r.SupplierNumber__c,'+
                'Supplier__r.FiscalIdentifier__c,Supplier__r.PatentNumber__c,Supplier__r.RC__c,Supplier__r.BankCountry__c,'+
                'Entity__r.CurrencyIsoCode,Entity__r.EntityCode__c'+
                ' FROM TechnicalPayment__c WHERE ' + filter;
            techPmntList = new List<TechnicalPayment__c>((List<TechnicalPayment__c>)Database.query(soqlQuery));
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByFilters', '[RESULTS] :' + techPmntList);
        return techPmntList;
    }
}