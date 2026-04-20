public without sharing class StockDeliveryController {
    
    public class LineWrapper {
        @AuraEnabled public String lineId;
        @AuraEnabled public String productId;
        @AuraEnabled public String stockProduitId;
        @AuraEnabled public String productName;
        @AuraEnabled public String brand;
        @AuraEnabled public Decimal qtyInitial; 
        @AuraEnabled public Decimal qtyRequested;
        @AuraEnabled public Decimal qtyInStock;
        @AuraEnabled public Decimal qtyToDeliver;
        @AuraEnabled public String photoUrl;
        @AuraEnabled public Boolean isInStock;
    }

    @AuraEnabled(cacheable=true)
    public static List<LineWrapper> getDeliveryData(Id purchaseOrderId, Id stockId) {
        List<LineWrapper> results = new List<LineWrapper>();

        // 1. Récupérer les lignes de la demande
        List<PurchasingLine__c> lines = [
            SELECT Id, ProductName__c, Product__c, Product__r.Name, 
                   Product__r.Marque__c, Product__r.Photo_URL__c, Reste_livrer__c ,Quantity__c
            FROM PurchasingLine__c 
            WHERE PurchaseOrder__c = :purchaseOrderId AND (Reste_livrer__c > 0 OR Reste_livrer__c = null) 
        ];
        
        Set<Id> pIds = new Set<Id>();
        for(PurchasingLine__c l : lines) if(l.Product__c != null) pIds.add(l.Product__c);
        
        // 2. Récupérer le stock
        Map<Id, Stock_produit__c> stockMap = new Map<Id, Stock_produit__c>();
        if(!pIds.isEmpty()) {
            for(Stock_produit__c sp : [SELECT Id, Produit__c, Quantite__c FROM Stock_produit__c 
                                       WHERE Stock__c = :stockId AND Produit__c IN :pIds]) {
                stockMap.put(sp.Produit__c, sp);
            }
        }

        // 3. Mapper les données
        for(PurchasingLine__c l : lines) {
            LineWrapper w = new LineWrapper();
            w.lineId = l.Id;
            w.productId = l.Product__c;
            w.productName = (l.Product__c != null) ? l.Product__r.Name : l.ProductName__c;
            w.brand = (l.Product__c != null) ? l.Product__r.Marque__c : '';
            w.photoUrl = (l.Product__c != null) ? l.Product__r.Photo_URL__c : '';
            w.qtyInitial = (l.Quantity__c != null) ? l.Quantity__c : 0; 
            w.qtyRequested = (l.Reste_livrer__c != null) ? l.Reste_livrer__c : w.qtyInitial;

            Stock_produit__c sp = stockMap.get(l.Product__c);
            w.stockProduitId = (sp != null) ? sp.Id : null;
            w.qtyInStock = (sp != null) ? sp.Quantite__c : 0;
            w.isInStock = (w.qtyInStock > 0);
            w.qtyToDeliver = Math.min(w.qtyRequested, w.qtyInStock);
            results.add(w);
        }
        return results;
    }
}