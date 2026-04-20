/**
 * @description DTO pour transporter les statistiques de budget
 * @author Generated
 * @date 2025
 */
public with sharing class BudgetStatDto {
    
    /**
     * @description Constructeur par défaut
     */
    public BudgetStatDto() {
        this.budgets = new List<BudgetRecord>();
        this.summary = new SummaryStats();
    }
    
    /**
     * @description Liste des enregistrements de budget
     */
    @AuraEnabled
    public List<BudgetRecord> budgets { get; set; }
    
    /**
     * @description Statistiques agrégées
     */
    @AuraEnabled
    public SummaryStats summary { get; set; }
    
    /**
     * @description Classe interne représentant un enregistrement de budget
     */
    public class BudgetRecord {
        @AuraEnabled
        public Id recordId { get; set; }
        
        @AuraEnabled
        public String name { get; set; }
        
        @AuraEnabled
        public String year { get; set; }
        
        @AuraEnabled
        public String entityId { get; set; }
        
        @AuraEnabled
        public String entityName { get; set; }
        
        @AuraEnabled
        public Decimal budgetAmount { get; set; }
        
        @AuraEnabled
        public Decimal committedAmount { get; set; }
        
        @AuraEnabled
        public Decimal remainingCommittedAmount { get; set; }
        
        @AuraEnabled
        public Decimal remainingAmount { get; set; }
        
        @AuraEnabled
        public Decimal engagementRate { get; set; }
        
        /**
         * @description Constructeur avec calcul automatique du taux d'engagement
         */
        public BudgetRecord(Budget__c budget) {
            this.recordId = budget.Id;
            this.name = budget.Name;
            this.year = String.valueOf(budget.Year__c);
            this.entityId = budget.Entity__c;
            this.entityName = budget.Entity__r?.Name;
            this.budgetAmount = budget.BudgetAmount__c != null ? budget.BudgetAmount__c : 0;
            this.committedAmount = budget.CommittedAmount__c != null ? budget.CommittedAmount__c : 0;
            this.remainingCommittedAmount = budget.RemainingCommittedAmount__c != null ? budget.RemainingCommittedAmount__c : 0;
            this.remainingAmount = budget.RemainingAmount__c != null ? budget.RemainingAmount__c : 0;
            
            // Calcul du taux d'engagement
            if (this.budgetAmount != 0) {
                this.engagementRate = (this.committedAmount / this.budgetAmount) * 100;
            } else {
                this.engagementRate = 0;
            }
        }
    }
    
    /**
     * @description Classe interne pour les statistiques agrégées
     */
    public class SummaryStats {
        @AuraEnabled
        public Decimal totalBudget { get; set; }
        
        @AuraEnabled
        public Decimal totalCommitted { get; set; }
        
        @AuraEnabled
        public Decimal totalRemainingCommitted { get; set; }
        
        @AuraEnabled
        public Decimal totalRemaining { get; set; }
        
        @AuraEnabled
        public Decimal globalEngagementRate { get; set; }
        
        @AuraEnabled
        public Integer recordCount { get; set; }
        
        /**
         * @description Constructeur par défaut
         */
        public SummaryStats() {
            this.totalBudget = 0;
            this.totalCommitted = 0;
            this.totalRemainingCommitted = 0;
            this.totalRemaining = 0;
            this.globalEngagementRate = 0;
            this.recordCount = 0;
        }
        
        /**
         * @description Calcule le taux d'engagement global
         */
        public void calculateGlobalRate() {
            if (this.totalBudget != 0) {
                this.globalEngagementRate = (this.totalCommitted / this.totalBudget) * 100;
            } else {
                this.globalEngagementRate = 0;
            }
        }
    }
    
    /**
     * @description Classe pour les données de graphique
     */
    public class ChartData {
        @AuraEnabled
        public List<String> labels { get; set; }
        
        @AuraEnabled
        public List<ChartDataset> datasets { get; set; }
        
        public ChartData() {
            this.labels = new List<String>();
            this.datasets = new List<ChartDataset>();
        }
    }
    
    /**
     * @description Dataset pour Chart.js
     */
    public class ChartDataset {
        @AuraEnabled
        public String label { get; set; }
        
        @AuraEnabled
        public List<Decimal> data { get; set; }
        
        @AuraEnabled
        public String backgroundColor { get; set; }
        
        @AuraEnabled
        public String borderColor { get; set; }
        
        public ChartDataset(String lbl, String bgColor, String bColor) {
            this.label = lbl;
            this.data = new List<Decimal>();
            this.backgroundColor = bgColor;
            this.borderColor = bColor;
        }
    }
}