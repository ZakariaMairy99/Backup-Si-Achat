public with sharing class BudgetStatsController {

    // Structure de données pour renvoyer les stats et les enregistrements
    public class BudgetStatDto {
        @AuraEnabled public Decimal totalBudget { get; set; }
        @AuraEnabled public Decimal totalCommitted { get; set; }
        @AuraEnabled public Decimal totalRemainingCommitted { get; set; }
        @AuraEnabled public Decimal totalRemaining { get; set; }
        @AuraEnabled public Decimal engagementRate { get; set; }
        @AuraEnabled public List<Budget__c> records { get; set; }

        public BudgetStatDto() {
            this.totalBudget = 0;
            this.totalCommitted = 0;
            this.totalRemainingCommitted = 0;
            this.totalRemaining = 0;
            this.engagementRate = 0;
            this.records = new List<Budget__c>();
        }
    }

    @AuraEnabled(cacheable=true)
    public static BudgetStatDto getBudgetStats(String year, Id entityId, Boolean summaryOnly) {
        BudgetStatDto result = new BudgetStatDto();
        
        // 1. Construction de la requête dynamique
        String query = 'SELECT Id, Name, Year__c, Entity__c, Entity__r.Name, ' +
                       'BudgetAmount__c, CommittedAmount__c, RemainingCommittedAmount__c, RemainingAmount__c ' +
                       'FROM Budget__c';
        
        List<String> filters = new List<String>();
        if (String.isNotBlank(year)) {
            filters.add('Year__c = :year');
        }
        // Cette condition fonctionne très bien avec un String vide ou un ID
        if (String.isNotBlank(entityId)) {
            filters.add('Entity__c = :entityId');
        }
        
        if (!filters.isEmpty()) {
            query += ' WHERE ' + String.join(filters, ' AND ');
        }
        
        query += ' ORDER BY Name ASC LIMIT 2000'; // Limite de sécurité pour l'affichage table

        // 2. Exécution avec sécurité (FLS)
        // Note: En mode "with sharing", l'accès aux enregistrements est géré. 
        // Pour FLS strict sur les champs, on utilise Security.stripInaccessible ou on laisse le LWC gérer si l'utilisateur ne voit pas le champ.
        SObjectAccessDecision securityDecision = Security.stripInaccessible(
            AccessType.READABLE,
            Database.query(query)
        );
        
        List<Budget__c> budgetList = (List<Budget__c>)securityDecision.getRecords();

        // 3. Calcul des totaux côté serveur
        for (Budget__c b : budgetList) {
            result.totalBudget += (b.BudgetAmount__c != null ? b.BudgetAmount__c : 0);
            result.totalCommitted += (b.CommittedAmount__c != null ? b.CommittedAmount__c : 0);
            result.totalRemainingCommitted += (b.RemainingCommittedAmount__c != null ? b.RemainingCommittedAmount__c : 0);
            result.totalRemaining += (b.RemainingAmount__c != null ? b.RemainingAmount__c : 0);
        }

        // Calcul du taux global
        if (result.totalBudget > 0) {
            result.engagementRate = (result.totalCommitted / result.totalBudget) * 100;
            result.engagementRate = result.engagementRate.setScale(2); // Arrondi 2 décimales
        }

        // Si on ne veut que le résumé (pour un dashboard light par ex), on vide la liste
        if (!summaryOnly) {
            result.records = budgetList;
        }

        return result;
    }
}