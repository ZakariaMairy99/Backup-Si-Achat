public with sharing class SupplyRequestController {
    
    // 1. Rechercher des produits (Nom ou Code)
    @AuraEnabled(cacheable=true)
    public static List<Product2> searchProducts(String searchTerm) {
        String key = '%' + searchTerm + '%';
        
        return [
            SELECT Id, Name, ProductCode, Description, 
                   (SELECT UnitPrice FROM PricebookEntries WHERE Pricebook2.IsStandard = true LIMIT 1) 
            FROM Product2 
            WHERE Name LIKE :key OR ProductCode LIKE :key
            WITH SECURITY_ENFORCED 
            LIMIT 10
        ];
    }

    // 2. Sauvegarder les lignes
    @AuraEnabled
    public static void saveLines(List<PurchasingLine__c> lines, Id parentId) {
        // Récupérer les infos du parent pour l'héritage (Entité, Centre Coût)
        PurchaseOrder__c parent = [SELECT Entity__c, CostCenter__c, CurrencyIsoCode FROM PurchaseOrder__c WHERE Id = :parentId LIMIT 1];
        
        // Assigner les valeurs par défaut
        for(PurchasingLine__c line : lines) {
            line.PurchaseOrder__c = parentId; // Lien Parent
            line.Entity__c = parent.Entity__c; // Héritage Entité
            line.CostCenter__c = parent.CostCenter__c; // Héritage Centre Coût
            
            // On s'assure que le RecordTypeId est le bon (remplacez par votre DeveloperName)
            // line.RecordTypeId = Schema.SObjectType.PurchasingLine__c.getRecordTypeInfosByDeveloperName().get('Ligne_Fourniture').getRecordTypeId();
        }
        
        if(Schema.sObjectType.PurchasingLine__c.isCreateable()) {
            insert lines;
        } else {
            throw new AuraHandledException('Erreur de droits : Impossible de créer des lignes.');
        }
    }
}