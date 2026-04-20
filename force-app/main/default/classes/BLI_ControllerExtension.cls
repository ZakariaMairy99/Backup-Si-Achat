public with sharing class BLI_ControllerExtension {
    
    public List<Mouvement_stock__c> lignesMouvements {get; set;}
    
    public BLI_ControllerExtension(ApexPages.StandardController stdController) {
        // Optionnel mais recommandé -- On s'assure que les champs du parent sont chargés
        if (!Test.isRunningTest()) {
            stdController.addFields(new List<String>{'Name', 'Date_de_livraison__c', 'Entite__c', 'Demande_source__c'});
        }
        
        Id bliId = stdController.getId();
        lignesMouvements = new List<Mouvement_stock__c>();
        
        if(bliId != null) {
            try {
                // LA REQUÊTE DOIT CONTENIR EXACTEMENT CE QUE LA PAGE VF UTILISE
                lignesMouvements = [
                    SELECT Id, 
                           Quantit_mouvement__c,
                           Date_mouvement__c,
                           // Chemin : Mouvement > Stock Produit > Produit > Champs
                           Stock_produit__r.Produit__r.Name, 
                           Stock_produit__r.Produit__r.Unit__c,
                           Stock_produit__r.Produit__r.Marque__c
                    FROM Mouvement_stock__c 
                    WHERE Bon_de_Livraison_Interne__c = :bliId
                    ORDER BY Produit__r.Name ASC
                ];
            } catch (Exception e) {
                System.debug('Erreur génération PDF : ' + e.getMessage());
            }
        }
    }
}