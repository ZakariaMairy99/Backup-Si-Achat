public with sharing class StockManagerController {
    
    // Fetch articles linked to the specific Warehouse ID
    @AuraEnabled(cacheable=true)
    public static List<OptionWrapper> getStockArticles(String stockId) {
        List<OptionWrapper> options = new List<OptionWrapper>();
        
        try {
            // Query the Junction Object. 
            // We fetch Article__r.Name to display the human-readable product name
            /* Stock_produit__c sp : [
                SELECT Id, Produit__r.Name, Produit__r.Marque__c, Quantite__c 
                FROM Stock_produit__c 
                WHERE Stock__c = :stockId
                AND Produit__r.Catalog__r.Supplier__r.RecordType.DeveloperName = 'Fournisseur_interne'
                ORDER BY Produit__r.Name ASC */
            for (
                Stock_produit__c sp : [
                SELECT Id, Produit__r.Name, Produit__r.Marque__c, Quantite__c 
                FROM Stock_produit__c 
                WHERE Stock__c = :stockId
                AND Produit__r.Catalog__r.Supplier__r.RecordType.DeveloperName = 'Fournisseur_interne'
                ORDER BY Produit__r.Name ASC
            ]) {
                // Label = Product Name, Value = Junction Record ID
                options.add(new OptionWrapper(sp.Produit__r.Name, sp.Id));
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching stock: ' + e.getMessage());
        }
        
        return options;
    }

    // Simple wrapper to format data for the Combobox
    public class OptionWrapper {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        
        public OptionWrapper(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
}