/*public without sharing class PurchasingLineController {

    @AuraEnabled
    public static void saveLines(List<Map<String, Object>> lines, Id parentId) {
        try {
            // 1. Récupérer la demande parente
            PurchaseOrder__c po = [SELECT Id, Entity__c, Supplier__c FROM PurchaseOrder__c WHERE Id = :parentId LIMIT 1];
            Id supplyRT = Schema.SObjectType.PurchasingLine__c.getRecordTypeInfosByDeveloperName().get('Ligne_demande_de_fournitures').getRecordTypeId();

            // --- GESTION DES DOUBLONS : RÉCUPÉRATION DES LIGNES EXISTANTES ---
            Map<Id, PurchasingLine__c> existingByProdId = new Map<Id, PurchasingLine__c>();
            Map<String, PurchasingLine__c> existingByManualName = new Map<String, PurchasingLine__c>();
            
            for(PurchasingLine__c l : [SELECT Id, Product__c, ProductName__c, Quantity__c 
                                       FROM PurchasingLine__c 
                                       WHERE PurchaseOrder__c = :parentId]) {
                if(l.Product__c != null) {
                    existingByProdId.put(l.Product__c, l);
                } else {
                    existingByManualName.put(l.ProductName__c, l);
                }
            }

            // --- PRÉPARATION DES PRODUITS MANUELS ---
            Set<String> manualNames = new Set<String>();
            for(Map<String, Object> mapLine : lines) {
                if(Boolean.valueOf(mapLine.get('isManual')) == true) {
                    manualNames.add((String)mapLine.get('ProductName__c'));
                }
            }

            // Chercher si ces produits "Spéciaux" existent déjà globalement
            Map<String, Id> existingSpecialProds = new Map<String, Id>();
            if(!manualNames.isEmpty()) {
                for(Product__c p : [SELECT Id, Name FROM Product__c WHERE Name IN :manualNames AND Produit_special__c = true]) {
                    existingSpecialProds.put(p.Name, p.Id);
                }
            }

            List<Product__c> prodsToCreate = new List<Product__c>();
            Map<Integer, Integer> lineIndexToProdIndex = new Map<Integer, Integer>(); 

            Set<Id> manualFamilyIds = new Set<Id>();
            for(Map<String, Object> mapLine : lines) {
                if(Boolean.valueOf(mapLine.get('isManual')) == true && mapLine.get('PurchaseFamilyCode__c') != null) {
                    manualFamilyIds.add((Id)mapLine.get('PurchaseFamilyCode__c'));
                }
            }

            Map<Id, Catalog__c> familyToCatalogMap = new Map<Id, Catalog__c>();
            Set<Id> entityIds = new Set<Id>();
            if(!manualFamilyIds.isEmpty()) {
                for(Catalog__c cat : [SELECT Id, PurchaseFamilyCode__c, PurchaseFamilyCode__r.EntityCode__c FROM Catalog__c WHERE PurchaseFamilyCode__c IN :manualFamilyIds]) {
                    familyToCatalogMap.put(cat.PurchaseFamilyCode__c, cat);
                    entityIds.add(cat.PurchaseFamilyCode__r.EntityCode__c);
                }
            }

            Map<Id, Id> entityToTVAMap = new Map<Id, Id>();
            if(!entityIds.isEmpty()) {
                for(VATCode__c tva : [SELECT Id, Entity__c FROM VATCode__c WHERE Entity__c IN :entityIds]) {
                    if(!entityToTVAMap.containsKey(tva.Entity__c)) entityToTVAMap.put(tva.Entity__c, tva.Id);
                }
            }

            for(Integer i=0; i<lines.size(); i++) {
                Map<String, Object> mapLine = lines[i];
                if(Boolean.valueOf(mapLine.get('isManual')) == true) {
                    String pName = (String)mapLine.get('ProductName__c');
                    if(!existingSpecialProds.containsKey(pName)) {
                        Product__c newP = new Product__c();
                        newP.Name = pName;
                        newP.Marque__c = (String)mapLine.get('brand');
                        newP.Unit__c = (String)mapLine.get('Unit__c');
                        newP.Produit_special__c = true;
                        newP.ProductType__c ='Charge';
                        newP.Price__c = 1.0;
                        
                        Id fId = (Id)mapLine.get('PurchaseFamilyCode__c');
                        if(familyToCatalogMap.containsKey(fId)) {
                            Catalog__c cat = familyToCatalogMap.get(fId);
                            newP.Catalog__c = cat.Id;
                            Id entId = cat.PurchaseFamilyCode__r.EntityCode__c;
                            if(entityToTVAMap.containsKey(entId)) newP.CodeTVA__c = entityToTVAMap.get(entId);
                        }
                        lineIndexToProdIndex.put(i, prodsToCreate.size());
                        prodsToCreate.add(newP);
                    }
                }
            }
            if(!prodsToCreate.isEmpty()) insert prodsToCreate;

            // Mettre à jour la map des produits spéciaux avec les nouveaux IDs
            for(Integer i : lineIndexToProdIndex.keySet()) {
                String name = (String)lines[i].get('ProductName__c');
                existingSpecialProds.put(name, prodsToCreate[lineIndexToProdIndex.get(i)].Id);
            }

            // 4. RÉCUPÉRER L'ENTITÉ POUR LE PARENT
            Set<Id> allFamilyIds = new Set<Id>();
            for(Map<String, Object> mapLine : lines) {
                if(mapLine.get('PurchaseFamilyCode__c') != null) allFamilyIds.add((Id)mapLine.get('PurchaseFamilyCode__c'));
            }
            Map<Id, Id> familyToEntityMap = new Map<Id, Id>();
            for(PurchaseFamilyCode__c f : [SELECT Id, EntityCode__c FROM PurchaseFamilyCode__c WHERE Id IN :allFamilyIds]) {
                familyToEntityMap.put(f.Id, f.EntityCode__c);
            }

            Id targetEntityId = po.Entity__c;
            if (targetEntityId == null && !familyToEntityMap.isEmpty()) {
                targetEntityId = familyToEntityMap.values()[0];
                po.Entity__c = targetEntityId;
                update po; 
            }

            // 5. PRÉPARER LES LIGNES (UPSERT)
            List<PurchasingLine__c> linesToUpsert = new List<PurchasingLine__c>();
            for(Integer i=0; i<lines.size(); i++) {
                Map<String, Object> mapLine = lines[i];
                Id prodId = (Id)mapLine.get('Product__c');
                String pName = (String)mapLine.get('ProductName__c');
                
                if(Boolean.valueOf(mapLine.get('isManual')) == true) {
                    prodId = existingSpecialProds.get(pName);
                }

                Decimal qtyToAdd = Decimal.valueOf(String.valueOf(mapLine.get('Quantity__c')));
                PurchasingLine__c targetLine = null;

                if(prodId != null && existingByProdId.containsKey(prodId)) {
                    targetLine = existingByProdId.get(prodId);
                } else if(prodId == null && existingByManualName.containsKey(pName)) {
                    targetLine = existingByManualName.get(pName);
                }

                if(targetLine != null) {
                    targetLine.Quantity__c = (targetLine.Quantity__c != null ? targetLine.Quantity__c : 0) + qtyToAdd;
                    linesToUpsert.add(targetLine);
                } else {
                    PurchasingLine__c pl = new PurchasingLine__c();
                    pl.PurchaseOrder__c = parentId;
                    pl.RecordTypeId = supplyRT;
                    pl.Entity__c = targetEntityId;
                    pl.Supplier__c = po.Supplier__c;
                    pl.Quantity__c = qtyToAdd;
                    pl.ProductName__c = pName;
                    pl.UnitPriceHT__c = 1.0;
                    pl.PurchaseFamilyCode__c = (Id)mapLine.get('PurchaseFamilyCode__c');
                    pl.CostCenter__c = (Id)mapLine.get('CostCenter__c');
                    pl.Budget__c = (Id)mapLine.get('Budget__c');
                    pl.DesiredDeliveryDate__c = mapLine.get('DesiredDeliveryDate__c') != null ? Date.valueOf((String)mapLine.get('DesiredDeliveryDate__c')) : System.today();
                    pl.Product__c = prodId;
                    
                    linesToUpsert.add(pl);
                    // Pour éviter doublons dans le même batch
                    if(prodId != null) existingByProdId.put(prodId, pl);
                    else existingByManualName.put(pName, pl);
                }
            }
            if(!linesToUpsert.isEmpty()) upsert linesToUpsert;

        } catch (Exception e) {
            throw new AuraHandledException('Erreur : ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Product__c> getEconomatProducts(String searchTerm) {
        String key = (searchTerm == null || searchTerm == '') ? '%' : '%' + searchTerm + '%';
        return [SELECT Id, Name, Photo_URL__c, Marque__c, Unit__c, Catalog__r.PurchaseFamilyCode__c FROM Product__c WHERE Catalog__r.Supplier__r.RecordType.DeveloperName = 'Fournisseur_interne' AND (Name LIKE :key OR Marque__c LIKE :key) ORDER BY Name ASC];
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getInitialData(Id purchaseOrderId) {
        Map<String, Object> result = new Map<String, Object>();
        List<Map<String, String>> ccOptions = new List<Map<String, String>>();
        for (CostCenter__c cc : [SELECT Id, Name FROM CostCenter__c ORDER BY Name LIMIT 100]) ccOptions.add(new Map<String, String>{'label' => cc.Name, 'value' => cc.Id});
        List<Map<String, String>> familyOptions = new List<Map<String, String>>();
        for (PurchaseFamilyCode__c fc : [SELECT Id, Name FROM PurchaseFamilyCode__c ORDER BY Name LIMIT 100]) familyOptions.add(new Map<String, String>{'label' => fc.Name, 'value' => fc.Id});
        List<Map<String, String>> unitOptions = new List<Map<String, String>>();
        for (Schema.PicklistEntry ple : Product__c.Unit__c.getDescribe().getPicklistValues()) unitOptions.add(new Map<String, String>{'label' => ple.getLabel(), 'value' => ple.getValue()});
        result.put('ccOptions', ccOptions);
        result.put('familyOptions', familyOptions);
        result.put('unitOptions', unitOptions);
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static Id getBudgetForLine(Id costCenterId, Id familyCodeId) {
        if(familyCodeId == null) return null;
        String currentYear = String.valueOf(System.today().year());
        List<Budget__c> budgets = [SELECT Id FROM Budget__c WHERE PurchaseFamilyCode__c = :familyCodeId AND Year__c = :currentYear LIMIT 1];
        return budgets.isEmpty() ? null : budgets[0].Id;
    }

    @AuraEnabled(cacheable=true)
    public static List<PurchasingLine__c> getPurchasingLines(Id purchaseOrderId) {
        return [SELECT Id, Name, Product__r.Name, Product__r.Marque__c, Product__r.Photo_URL__c, 
                       Product__r.Unit__c, Quantity__c, CostCenter__r.Name, DeliveryPlace__r.Name,
                       DesiredDeliveryDate__c, ProductName__c, UnitPriceHT__c, HTAmount__c, 
                       TTCAmount__c, TECH_TVAAmount__c, Budget__c, Budget__r.Name,
                       PurchaseFamilyCode__c, PurchaseFamilyCode__r.Name
                FROM PurchasingLine__c
                WHERE PurchaseOrder__c = :purchaseOrderId
                ORDER BY CreatedDate DESC];
    }

    @AuraEnabled
    public static void deleteLine(Id lineId) {
        delete [SELECT Id FROM PurchasingLine__c WHERE Id = :lineId];
    }
}*/
public without sharing class PurchasingLineController {

    @AuraEnabled
    public static void saveLines(List<Map<String, Object>> lines, Id parentId) {
        try {
            // 1. Récupérer la demande parente
            PurchaseOrder__c po = [SELECT Id, Entity__c, Supplier__c FROM PurchaseOrder__c WHERE Id = :parentId LIMIT 1];
            Id supplyRT = Schema.SObjectType.PurchasingLine__c.getRecordTypeInfosByDeveloperName().get('Ligne_demande_de_fournitures').getRecordTypeId();

            // --- GESTION DES DOUBLONS : RÉCUPÉRATION AVEC CLÉ COMPOSÉE (PRODUIT + CC + DATE) ---
            // On remplace les deux maps simples par une map à clé unique combinée
            Map<String, PurchasingLine__c> existingMap = new Map<String, PurchasingLine__c>();
            
            for(PurchasingLine__c l : [SELECT Id, Product__c, ProductName__c, Quantity__c, CostCenter__c, DesiredDeliveryDate__c 
                                       FROM PurchasingLine__c 
                                       WHERE PurchaseOrder__c = :parentId]) {
                
                // On crée une clé unique : ID_PRODUIT (ou Nom) + ID_CC + DATE
                String key = (l.Product__c != null ? String.valueOf(l.Product__c) : l.ProductName__c) 
                           + '|' + String.valueOf(l.CostCenter__c) 
                           + '|' + String.valueOf(l.DesiredDeliveryDate__c);
                
                existingMap.put(key, l);
            }

            // --- PRÉPARATION DES PRODUITS MANUELS (VOTRE LOGIQUE ORIGINALE) ---
            Set<String> manualNames = new Set<String>();
            for(Map<String, Object> mapLine : lines) {
                if(Boolean.valueOf(mapLine.get('isManual')) == true) {
                    manualNames.add((String)mapLine.get('ProductName__c'));
                }
            }

            Map<String, Id> existingSpecialProds = new Map<String, Id>();
            if(!manualNames.isEmpty()) {
                for(Product__c p : [SELECT Id, Name FROM Product__c WHERE Name IN :manualNames AND Produit_special__c = true]) {
                    existingSpecialProds.put(p.Name, p.Id);
                }
            }

            List<Product__c> prodsToCreate = new List<Product__c>();
            Map<Integer, Integer> lineIndexToProdIndex = new Map<Integer, Integer>(); 

            Set<Id> manualFamilyIds = new Set<Id>();
            for(Map<String, Object> mapLine : lines) {
                if(Boolean.valueOf(mapLine.get('isManual')) == true && mapLine.get('PurchaseFamilyCode__c') != null) {
                    manualFamilyIds.add((Id)mapLine.get('PurchaseFamilyCode__c'));
                }
            }

            Map<Id, Catalog__c> familyToCatalogMap = new Map<Id, Catalog__c>();
            Set<Id> entityIds = new Set<Id>();
            if(!manualFamilyIds.isEmpty()) {
                for(Catalog__c cat : [SELECT Id, PurchaseFamilyCode__c, PurchaseFamilyCode__r.EntityCode__c FROM Catalog__c WHERE PurchaseFamilyCode__c IN :manualFamilyIds]) {
                    familyToCatalogMap.put(cat.PurchaseFamilyCode__c, cat);
                    entityIds.add(cat.PurchaseFamilyCode__r.EntityCode__c);
                }
            }

            Map<Id, Id> entityToTVAMap = new Map<Id, Id>();
            if(!entityIds.isEmpty()) {
                for(VATCode__c tva : [SELECT Id, Entity__c FROM VATCode__c WHERE Entity__c IN :entityIds]) {
                    if(!entityToTVAMap.containsKey(tva.Entity__c)) entityToTVAMap.put(tva.Entity__c, tva.Id);
                }
            }

            for(Integer i=0; i<lines.size(); i++) {
                Map<String, Object> mapLine = lines[i];
                if(Boolean.valueOf(mapLine.get('isManual')) == true) {
                    String pName = (String)mapLine.get('ProductName__c');
                    if(!existingSpecialProds.containsKey(pName)) {
                        Product__c newP = new Product__c();
                        newP.Name = pName;
                        newP.Marque__c = (String)mapLine.get('brand');
                        newP.Unit__c = (String)mapLine.get('Unit__c');
                        newP.Produit_special__c = true;
                        newP.ProductType__c ='Charge';
                        newP.Price__c = 1.0;
                        
                        Id fId = (Id)mapLine.get('PurchaseFamilyCode__c');
                        if(familyToCatalogMap.containsKey(fId)) {
                            Catalog__c cat = familyToCatalogMap.get(fId);
                            newP.Catalog__c = cat.Id;
                            Id entId = cat.PurchaseFamilyCode__r.EntityCode__c;
                            if(entityToTVAMap.containsKey(entId)) newP.CodeTVA__c = entityToTVAMap.get(entId);
                        }
                        lineIndexToProdIndex.put(i, prodsToCreate.size());
                        prodsToCreate.add(newP);
                    }
                }
            }
            if(!prodsToCreate.isEmpty()) insert prodsToCreate;

            for(Integer i : lineIndexToProdIndex.keySet()) {
                String name = (String)lines[i].get('ProductName__c');
                existingSpecialProds.put(name, prodsToCreate[lineIndexToProdIndex.get(i)].Id);
            }

            Set<Id> allFamilyIds = new Set<Id>();
            for(Map<String, Object> mapLine : lines) {
                if(mapLine.get('PurchaseFamilyCode__c') != null) allFamilyIds.add((Id)mapLine.get('PurchaseFamilyCode__c'));
            }
            Map<Id, Id> familyToEntityMap = new Map<Id, Id>();
            for(PurchaseFamilyCode__c f : [SELECT Id, EntityCode__c FROM PurchaseFamilyCode__c WHERE Id IN :allFamilyIds]) {
                familyToEntityMap.put(f.Id, f.EntityCode__c);
            }

            Id targetEntityId = po.Entity__c;
            if (targetEntityId == null && !familyToEntityMap.isEmpty()) {
                targetEntityId = familyToEntityMap.values()[0];
                po.Entity__c = targetEntityId;
                update po; 
            }

            // --- PRÉPARATION DES LIGNES (UPSERT AVEC LOGIQUE DE COMPARAISON CORRIGÉE) ---
            List<PurchasingLine__c> linesToUpsert = new List<PurchasingLine__c>();
            for(Integer i=0; i<lines.size(); i++) {
                Map<String, Object> mapLine = lines[i];
                Id prodId = (Id)mapLine.get('Product__c');
                String pName = (String)mapLine.get('ProductName__c');
                Id ccId = (Id)mapLine.get('CostCenter__c');
                String dDate = String.valueOf(mapLine.get('DesiredDeliveryDate__c')); // Format YYYY-MM-DD
                
                if(Boolean.valueOf(mapLine.get('isManual')) == true) {
                    prodId = existingSpecialProds.get(pName);
                }

                Decimal qtyToAdd = Decimal.valueOf(String.valueOf(mapLine.get('Quantity__c')));
                
                // On génère la clé d'identité pour la ligne actuelle
                String currentKey = (prodId != null ? String.valueOf(prodId) : pName) 
                                  + '|' + String.valueOf(ccId) 
                                  + '|' + dDate;

                if(existingMap.containsKey(currentKey)) {
                    // SI LA LIGNE (PRODUIT + CC + DATE) EXISTE DÉJÀ -> FUSION
                    PurchasingLine__c targetLine = existingMap.get(currentKey);
                    targetLine.Quantity__c = (targetLine.Quantity__c != null ? targetLine.Quantity__c : 0) + qtyToAdd;
                    linesToUpsert.add(targetLine);
                } else {
                    // SINON -> CRÉATION NOUVELLE LIGNE
                    PurchasingLine__c pl = new PurchasingLine__c();
                    pl.PurchaseOrder__c = parentId;
                    pl.RecordTypeId = supplyRT;
                    pl.Entity__c = targetEntityId;
                    pl.Supplier__c = po.Supplier__c;
                    pl.Quantity__c = qtyToAdd;
                    pl.ProductName__c = pName;
                    pl.UnitPriceHT__c = 1.0;
                    pl.PurchaseFamilyCode__c = (Id)mapLine.get('PurchaseFamilyCode__c');
                    pl.CostCenter__c = ccId;
                    pl.Budget__c = (Id)mapLine.get('Budget__c');
                    pl.DesiredDeliveryDate__c = mapLine.get('DesiredDeliveryDate__c') != null ? Date.valueOf((String)mapLine.get('DesiredDeliveryDate__c')) : System.today();
                    pl.Product__c = prodId;
                    
                    linesToUpsert.add(pl);
                    // Pour éviter les doublons au sein du même panier de sauvegarde
                    existingMap.put(currentKey, pl);
                }
            }
            if(!linesToUpsert.isEmpty()) upsert linesToUpsert;

        } catch (Exception e) {
            throw new AuraHandledException('Erreur : ' + e.getMessage());
        }
    }

    // --- AUTRES MÉTHODES (NON MODIFIÉES) ---

    @AuraEnabled(cacheable=true)
    public static List<Product__c> getEconomatProducts(String searchTerm) {
        String key = (searchTerm == null || searchTerm == '') ? '%' : '%' + searchTerm + '%';
        return [SELECT Id, Name, Photo_URL__c, Marque__c, Unit__c, Catalog__r.PurchaseFamilyCode__c FROM Product__c WHERE Catalog__r.Supplier__r.RecordType.DeveloperName = 'Fournisseur_interne' AND (Name LIKE :key OR Marque__c LIKE :key) ORDER BY Name ASC];
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getInitialData(Id purchaseOrderId) {
        Map<String, Object> result = new Map<String, Object>();
        List<Map<String, String>> ccOptions = new List<Map<String, String>>();
        for (CostCenter__c cc : [SELECT Id, Name FROM CostCenter__c ORDER BY Name LIMIT 100]) ccOptions.add(new Map<String, String>{'label' => cc.Name, 'value' => cc.Id});
        List<Map<String, String>> familyOptions = new List<Map<String, String>>();
        for (PurchaseFamilyCode__c fc : [SELECT Id, Name FROM PurchaseFamilyCode__c ORDER BY Name LIMIT 100]) familyOptions.add(new Map<String, String>{'label' => fc.Name, 'value' => fc.Id});
        List<Map<String, String>> unitOptions = new List<Map<String, String>>();
        for (Schema.PicklistEntry ple : Product__c.Unit__c.getDescribe().getPicklistValues()) unitOptions.add(new Map<String, String>{'label' => ple.getLabel(), 'value' => ple.getValue()});
        result.put('ccOptions', ccOptions);
        result.put('familyOptions', familyOptions);
        result.put('unitOptions', unitOptions);
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static Id getBudgetForLine(Id costCenterId, Id familyCodeId) {
        if(familyCodeId == null) return null;
        String currentYear = String.valueOf(System.today().year());
        List<Budget__c> budgets = [SELECT Id FROM Budget__c WHERE PurchaseFamilyCode__c = :familyCodeId AND Year__c = :currentYear LIMIT 1];
        return budgets.isEmpty() ? null : budgets[0].Id;
    }

    @AuraEnabled(cacheable=true)
    public static List<PurchasingLine__c> getPurchasingLines(Id purchaseOrderId) {
        return [SELECT Id, Name, Product__r.Name, Product__r.Marque__c, Product__r.Photo_URL__c, 
                       Product__r.Unit__c, Quantity__c, CostCenter__r.Name, 
                       DesiredDeliveryDate__c, ProductName__c, UnitPriceHT__c, HTAmount__c, 
                       TTCAmount__c, TECH_TVAAmount__c, Budget__c, Budget__r.Name,
                       PurchaseFamilyCode__c, PurchaseFamilyCode__r.Name
                FROM PurchasingLine__c
                WHERE PurchaseOrder__c = :purchaseOrderId
                ORDER BY CreatedDate DESC];
    }

    @AuraEnabled
    public static void deleteLine(Id lineId) {
        delete [SELECT Id FROM PurchasingLine__c WHERE Id = :lineId];
    }
}