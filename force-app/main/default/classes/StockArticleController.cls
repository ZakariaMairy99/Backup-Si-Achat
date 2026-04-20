public with sharing class StockArticleController {
    
     @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getStockAtDate(Id stockId, Date targetDate) {
        Map<Id, Map<String, Object>> latestStockByProduct = new Map<Id, Map<String, Object>>();

        // On prend le début du jour suivant pour inclure tous les mouvements du jour sélectionné
        DateTime targetDateTime = DateTime.newInstance(targetDate.addDays(1), Time.newInstance(0, 0, 0, 0));

        // Requête sur les mouvements de stock liés au nouvel objet Stock_produit__c
        List<Mouvement_stock__c> mouvements = [
            SELECT Stock_produit__c, 
                   Stock_produit__r.Name, 
                   Stock_produit__r.Produit__r.Name, 
                   Stock_apres_mouvement__c, 
                   Date_mouvement__c,
                   Stock_produit__r.Statut_Alerte__c,
                   Stock_produit__r.Seuil_d_alerte__c
            FROM Mouvement_stock__c
            WHERE Stock_produit__r.Stock__c = :stockId 
            AND Date_mouvement__c < :targetDateTime
            ORDER BY Date_mouvement__c ASC, CreatedDate ASC
        ];

        for(Mouvement_stock__c m : mouvements) {
            Map<String, Object> item = new Map<String, Object>();
            
            item.put('Id', m.Stock_produit__c); 
            item.put('StockRef', m.Stock_produit__r.Name);
            item.put('ArticleName', m.Stock_produit__r.Produit__r.Name); // Gardé 'ArticleName' pour le LWC
            item.put('Quantite', m.Stock_apres_mouvement__c); 
            item.put('Date', m.Date_mouvement__c);
            item.put('StatutAlerte', m.Stock_produit__r.Statut_Alerte__c);
            item.put('SeuilAlerte', m.Stock_produit__r.Seuil_d_alerte__c);
            
            // On écrase à chaque fois pour ne garder que le dernier mouvement avant la date cible
            latestStockByProduct.put(m.Stock_produit__c, item);
        }

        return latestStockByProduct.values();
    }

    @AuraEnabled(cacheable=true)
    public static List<Stock_produit__c> getStockProducts(Id stockId) {
        return [SELECT Id, Name, Produit__r.Name, Quantite__c, Date__c, Statut_Alerte__c, Seuil_d_alerte__c
                FROM Stock_produit__c 
                WHERE Stock__c = :stockId 
                ORDER BY Produit__r.Name ASC];
    }
}