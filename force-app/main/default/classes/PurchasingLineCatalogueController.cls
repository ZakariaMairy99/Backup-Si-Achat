public with sharing class PurchasingLineCatalogueController {

    @AuraEnabled(cacheable=true)
    public static List<PurchasingLine__c> getPurchasingLines(Id purchaseOrderId) {
        if (purchaseOrderId == null) return new List<PurchasingLine__c>();

        return [
            SELECT Id, Name,
                   Ic__c, ProductName__c,
                   UnitPriceHT__c, Quantity__c, UnitOfMeasure__c,
                   HTAmount__c, VATAmount__c, TTCAmount__c,
                   CurrencyIsoCode,
                   Product__r.Name,
                   PurchaseFamilyCode__r.Name,
                   CostCenter__r.Name,
                   Supplier__r.Name,
                   Budget__r.Name,
                   PurchasingUnit__r.Name,
                   DesiredDeliveryDate__c,
                   DeliveryPlace__r.Name,
                   FullDescription__c
            FROM PurchasingLine__c
            WHERE PurchaseOrder__c = :purchaseOrderId
            ORDER BY CreatedDate DESC
        ];
    }

    @AuraEnabled
    public static void deleteLine(Id lineId) {
        if (lineId == null) return;
        delete [SELECT Id FROM PurchasingLine__c WHERE Id = :lineId LIMIT 1];
    }
}