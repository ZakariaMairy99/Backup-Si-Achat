public with sharing class SearchProductController {

    @AuraEnabled
    public static List < Product__c > fetchProduct(String searchKeyWord) {
        return EM003_Product.getListBySearchKeyName(searchKeyWord);
    }
    
    @AuraEnabled
    public static List < Product__c > getAll() {
        return EM003_Product.getALL();
    }
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Modification 
     * @description Méthode permettant de rechercher les produits qui respectent les filtres en parametres  
     * @param productName String extrait de nom du produit
     * @param catalogName String extrait de nom du catalogue
     * @param supplierId String l'id de fournisseur 
     * @return List<Product__c> list of Product__c
     */
    @AuraEnabled(cacheable=true)
    public static List < Product__c > searchProductsUsingFilters(String productName,String catalogName,String supplierId) {
        return EM003_Product.getListBySearchUsingFilters(productName,catalogName,supplierId);
    }

    /**
     * @author D&A TECHNOLOGIES

     * @date Modification 
     * @description Méthode permettant de rechercher les produits qui respectent les filtres en parametres (avec pagination)
     * @param currencyCode String currencyCode 
     * @param productName String extrait de nom du produit
     * @param catalogName String extrait de nom du catalogue
     * @param supplierId String l'id de fournisseur
     * @return List<Product__c> list of Product__c
     */
    @AuraEnabled(cacheable=true)
    public static List < Product__c > searchProductsUsingFiltersByOffset(String entityId,String currencyCode,String productName,String catalogName,String supplierId,Integer v_Offset, Integer v_pagesize) {
        return EM003_Product.getListBySearchUsingFiltersByOffset(entityId,currencyCode,productName,catalogName,supplierId,v_Offset,v_pagesize);
    }

    /**

     * @date Modification 
     * @description Méthode permettant de calculer le nombre de records apres le filtre
     * @param currencyCode String currencyCode 
     * @param productName String extrait de nom du produit
     * @param catalogName String extrait de nom du catalogue
     * @param supplierId String l'id de fournisseur
     * @return Integer
     */
    @AuraEnabled(cacheable=true)
    public static Integer countSearchProducts(String entityId,String currencyCode,String productName,String catalogName,String supplierId) {
        return EM003_Product.countSearchProducts(entityId,currencyCode,productName,catalogName,supplierId);
    }


    /**
     * @author D&A TECHNOLOGIES

     * @date Modification 
     * @description Méthode permettant de chercher les fournisseurs qui respectent les filtres en parametres 
     * @param currencyCode String currencyCode 
     * @param productName String extrait de nom du produit
     * @param catalogName String extrait de nom du catalogue
     * @return List<Product__c> list of Product__c
     */
    @AuraEnabled(cacheable=true)
    public static List < Account > searchSuppliersUsingFilters(String entityId,String currencyCode,String productName,String catalogName) {
        return EM003_Product.searchSuppliersByProductInfos(entityId,currencyCode,productName,catalogName);
    }
    
    /**
     * @author D&A TECHNOLOGIES


     * @description Méthode permettant d'ajouter les lignes d'achats avec catalogue 
     * @param purchaseOrderId l'id de la demande d'achat
     * @param selectedItems list des articles sélectionnés
     */
    @AuraEnabled
    public static void addProductsToPurchaseOrder(Id entityId, Id purchaseOrderId, List<Map<String,String>> selectedItems) {

        System.debug('addProductsToPurchaseOrder()');
        PurchaseOrder__c da = EM002_PurchaseOrder.getListByIds(new Set<Id>{purchaseOrderId}).get(0);
        Set<Id> productIds = new Set<Id>();
        List<PurchasingLine__c> purchasingLines = new List<PurchasingLine__c>();
        List<PurchasingLine__c> linesToUpdate = new List<PurchasingLine__c>();
        Set<Id> updatedIds = new Set<Id>();

        for (Map<String,String> lineObj : selectedItems) {
            productIds.add(lineObj.get('ProductId'));
        }

        Map<Id, Product__c> selectedProducts = new Map<Id, Product__c>(EM003_Product.getListByIds(productIds));

        Map<String, PurchasingLine__c> existingByKey = new Map<String, PurchasingLine__c>();
        for (PurchasingLine__c pl : [
            SELECT Id, Product__c, Quantity__c, CostCenter__c, PurchaseFamilyCode__c, DesiredDeliveryDate__c, DeliveryPlace__c
            FROM PurchasingLine__c
            WHERE PurchaseOrder__c = :purchaseOrderId
            AND Product__c IN :productIds
            AND RecordTypeId = :EM004_PurchasingLine.RT_WITH_CATALOG
        ]) {
            String k =
                String.valueOf(pl.Product__c) + '|' +
                String.valueOf(pl.CostCenter__c) + '|' +
                String.valueOf(pl.PurchaseFamilyCode__c) + '|' +
                String.valueOf(pl.DesiredDeliveryDate__c) + '|' +
                String.valueOf(pl.DeliveryPlace__c);
            existingByKey.put(k, pl);
        }

        Map<String, PurchasingLine__c> newByKey = new Map<String, PurchasingLine__c>();

        for (Map<String,String> lineObj : selectedItems) {

            Id prodId = (Id) lineObj.get('ProductId');
            Product__c produit = selectedProducts.get(prodId);
            if (produit == null) continue;

            Decimal qtyToAdd = Decimal.valueOf(lineObj.get('Quantity'));
            String ccId = lineObj.get('CostCenterId');
            String famId = lineObj.get('PurchaseFamilyCodeId');
            Date desiredDate = Date.parse(lineObj.get('DesiredDeliveryDate'));
            String placeId = lineObj.get('DeliveryPlaceId');

            String key =
                String.valueOf(prodId) + '|' +
                String.valueOf(ccId) + '|' +
                String.valueOf(famId) + '|' +
                String.valueOf(desiredDate) + '|' +
                String.valueOf(placeId);

            if (existingByKey.containsKey(key)) {
                PurchasingLine__c existing = existingByKey.get(key);
                existing.Quantity__c = (existing.Quantity__c == null ? 0 : existing.Quantity__c) + qtyToAdd;

                if (updatedIds.add(existing.Id)) {
                    linesToUpdate.add(existing);
                }
                continue;
            }

            if (newByKey.containsKey(key)) {
                PurchasingLine__c pending = newByKey.get(key);
                pending.Quantity__c = (pending.Quantity__c == null ? 0 : pending.Quantity__c) + qtyToAdd;
                continue;
            }

            PurchasingLine__c line = new PurchasingLine__c();
            line.RecordTypeId = EM004_PurchasingLine.RT_WITH_CATALOG;
            line.Entity__c = entityId;
            line.PurchaseOrder__c = purchaseOrderId;
            line.Catalog__c = produit.Catalog__c;
            line.Supplier__c = produit.Supplier__c;
            line.ProductType__c = produit.ProductType__c;

            if (line.ProductType__c == EM004_PurchasingLine.TYPE_PRODUCT_ASSET) {
                line.AccountAssignement__c = EM004_PurchasingLine.ACCOUNT_ASSIGNEMENT_ASSET;
            } else {
                line.AccountAssignement__c = EM004_PurchasingLine.ACCOUNT_ASSIGNEMENT_COST;
            }

            if (da.AssetCode__c != null && line.ProductType__c == EM004_PurchasingLine.TYPE_PRODUCT_ASSET) {
                line.AssetCode__c = da.AssetCode__c;
            }

            line.CostCenter__c = ccId;
            line.PurchaseFamilyCode__c = famId;
            line.DesiredDeliveryDate__c = desiredDate;
            line.DeliveryPlace__c = placeId;
            line.Product__c = produit.Id;
            line.ProductName__c = produit.Name;
            line.Quantity__c = qtyToAdd;
            line.UnitOfMeasure__c = produit.Unit__c;
            line.TVACode__c = produit.CodeTVA__c;
            line.UnitPriceHT__c = produit.Price__c;

            newByKey.put(key, line);
            purchasingLines.add(line);
        }

        System.debug(purchasingLines);

        try {

            if (purchasingLines.size() > 0) {
                EM004_PurchasingLine.insertPurchasingLines(purchasingLines);
            }

            if (linesToUpdate.size() > 0) {
                update linesToUpdate;
            }

        } catch (Exception e) {
            System.debug('Une erreur s\'est produite: ' + e.getLineNumber() + ' : ' + e.getMessage());
            throw new AuraHandledException('Une erreur s\'est produite: ' + e.getLineNumber() + ' : ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<CostCenter__c> getCostCenters(Id entityId) {
        return [
            SELECT Id, Name
            FROM CostCenter__c
            WHERE Entite__c = :entityId
            ORDER BY Name
            LIMIT 100
        ];
    }

    @AuraEnabled(cacheable=true)
    public static List<Address__c> getDeliveryPlaces(Id entityId) {
        return [
            SELECT Id, Name
            FROM Address__c
            WHERE Entity__c = :entityId
            ORDER BY Name
            LIMIT 100
        ];
    }

    

}