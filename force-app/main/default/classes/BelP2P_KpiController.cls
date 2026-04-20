public with sharing class BelP2P_KpiController {
    
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getSupplierKpis(Id recordId) {
        Map<String, Object> results = new Map<String, Object>();
        
        // Initialize default values
        results.put('nbrDa', 0);
        results.put('nbrFactures', 0);
        results.put('nbrBc', 0);
        results.put('chiffreAffaires', 0.0);

        try {
            if (String.isNotBlank(recordId)) {
                // 1. DA (PurchaseOrder__c)
                AggregateResult[] daResult = [SELECT COUNT(Id) cnt FROM PurchaseOrder__c WHERE Supplier__c = :recordId];
                if (!daResult.isEmpty() && daResult[0].get('cnt') != null) {
                    results.put('nbrDa', (Integer)daResult[0].get('cnt'));
                }

                // 2. Factures (Invoice__c)
                AggregateResult[] invResult = [SELECT COUNT(Id) cnt FROM Invoice__c WHERE Supplier__c = :recordId];
                if (!invResult.isEmpty() && invResult[0].get('cnt') != null) {
                    results.put('nbrFactures', (Integer)invResult[0].get('cnt'));
                }

                // 3. BC Count and 4. Chiffre d'affaires (OrderForm__c)
                AggregateResult[] bcResult = [SELECT COUNT(Id) cnt, SUM(TotalCostTTC__c) ca FROM OrderForm__c WHERE Provider__c = :recordId];
                if (!bcResult.isEmpty()) {
                    if (bcResult[0].get('cnt') != null) {
                        results.put('nbrBc', (Integer)bcResult[0].get('cnt'));
                    }
                    if (bcResult[0].get('ca') != null) {
                        results.put('chiffreAffaires', (Decimal)bcResult[0].get('ca'));
                    }
                }
            }
        } catch (Exception e) {
            System.debug('Error fetching Supplier KPIs: ' + e.getMessage());
            // Optionally throw AuraHandledException here
        }
        
        return results;
    }
}