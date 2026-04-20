public with sharing class PurchasingDashboardController {

    public class ChartData {
        @AuraEnabled public String status {get;set;}
        @AuraEnabled public Integer count {get;set;}
        
        public ChartData(String status, Integer count) {
            this.status = status;
            this.count = count;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<ChartData> getPurchaseStats() {
        List<ChartData> data = new List<ChartData>();
        
        for (AggregateResult ar : [
            SELECT Status__c, COUNT(Id) total 
            FROM PurchaseOrder__c 
            WHERE Status__c IN ('Validée', 'Rejetée', 'Livrée', 'Brouillon')
            GROUP BY Status__c
        ]) {
            String status = (String)ar.get('Status__c');
            Integer count = (Integer)ar.get('total');
            data.add(new ChartData(status, count));
        }
        return data;
    }

    @AuraEnabled(cacheable=true)
    public static List<PurchaseOrder__c> getRecentRequests() {
        return [
            SELECT Id, Name, Description__c, CostCenter__c, Entity__c, Status__c, CreatedDate, Owner.Name
            FROM PurchaseOrder__c
            WHERE Status__c IN ('Validée', 'Rejetée', 'Livrée', 'Brouillon')
            ORDER BY CreatedDate DESC
            LIMIT 10
        ];
    }
}