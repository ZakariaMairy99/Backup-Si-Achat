public with sharing class BudgetPieChartController {

    public class ChartData {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public Decimal value { get; set; }

        public ChartData(String label, Decimal value) {
            this.label = label;
            this.value = value;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<ChartData> getBudgetByStatus() {
        Map<String, Decimal> statusSums = new Map<String, Decimal>{
            'Actif' => 0,
            'Inactif' => 0,
            'Expiré' => 0
        };

        Integer currentYear = Date.today().year();

        // On groupe par Année (champ physique)
        String query = 'SELECT Year__c, SUM(BudgetAmount__c) totalAmount ' +
                       'FROM Budget__c ' +
                       'WHERE Year__c != null ' + 
                       'GROUP BY Year__c';

        for (AggregateResult ar : Database.query(query)) {
            String yearStr = (String)ar.get('Year__c');
            Decimal amount = (Decimal)ar.get('totalAmount');
            if (amount == null) amount = 0;

            if (String.isNotBlank(yearStr) && yearStr.isNumeric()) {
                Integer recordYear = Integer.valueOf(yearStr);
                String statusLabel = '';

                if (recordYear == currentYear) statusLabel = 'Actif';
                else if (recordYear > currentYear) statusLabel = 'Inactif';
                else if (recordYear < currentYear) statusLabel = 'Expiré';

                if (statusSums.containsKey(statusLabel)) {
                    statusSums.put(statusLabel, statusSums.get(statusLabel) + amount);
                }
            }
        }

        List<ChartData> resultList = new List<ChartData>();
        for (String status : statusSums.keySet()) {
            if (statusSums.get(status) > 0) {
                resultList.add(new ChartData(status, statusSums.get(status)));
            }
        }
        return resultList;
    }
}