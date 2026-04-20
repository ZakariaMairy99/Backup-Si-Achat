/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Datas Manager 003 - Gestion des requêtes sur l'objet Product
*/
public with sharing class DM003_Product {

    private static String CLASS_NAME = 'DM003_Product';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Product__c');

    public static List<Product__c> getAll() {
         
         
        List<Product__c> productList = new List<Product__c>();
         
        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ',Supplier__r.name FROM Product__c ';
        productList = new List<Product__c>((List<Product__c>)Database.query(soqlQuery));
         
         
        PAD.debugLogEnd(CLASS_NAME, 'getListBySearchKeyName', '[RESULTS] :' + productList);
         
        return productList;
    }

    
    /**
     * @description Method to get a list of Catalog__c by ids
     * @param list of product 
     * @return List<Product__c> list of catalog
     */
    public static List<Product__c> getListBySearchKeyName(String searchKeyWord) {

        PAD.debugLogBegin(CLASS_NAME, 'getListBySearchKeyName', '[searchKeyWord] :' + searchKeyWord);

        List<Product__c> productList = new List<Product__c>();

        if (searchKeyWord != null) {
            String searchKey = searchKeyWord + '%';
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ',Supplier__r.name FROM Product__c where Name LIKE: searchKey LIMIT 500';
            productList = new List<Product__c>((List<Product__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListBySearchKeyName', '[RESULTS] :' + productList);

        return productList;
    }


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant de chercher les produits qui respectent les filtres en parametres 
     * @param productName String extrait de nom du produit
     * @param catalogName String extrait de nom du catalogue
     * @param supplierId String l'id de fournisseur
     * @return List<Product__c> list of Product__c
     */
    public static List<Product__c> getListBySearchUsingFilters(String productName,String catalogName,String supplierId) {

        PAD.debugLogBegin(CLASS_NAME, 'getListBySearchUsingFilters', '[productName , catalogName ,supplierId ] :' + productName+','+catalogName+','+supplierId);
        List<Product__c> productList = new List<Product__c>();

        if(productName == NULL){
            productName = '%';
        }else{productName += '%';productName='%'+productName;}
        if(catalogName == NULL){
            catalogName = '%';
        }else{catalogName += '%';catalogName='%'+catalogName;}

        String soqlQuery = 'SELECT ' + ALL_FIELDS + ',Supplier__r.name,	Catalog__r.Title__c FROM Product__c where Name LIKE: productName '+
        'and Catalog__r.Title__c LIKE: catalogName ';
        if(supplierId != NULL && supplierId !=''){
            soqlQuery += 'and Supplier__c =: supplierId ';
        }
        soqlQuery += 'LIMIT 500';
        productList = new List<Product__c>((List<Product__c>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getListBySearchUsingFilters', '[RESULTS] :' + productList);

        return productList;
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant de chercher les fournisseurs qui respectent les filtres en parametres a partir de l'objet Product__c 
     * @param productName String extrait de nom du produit
     * @param catalogName String extrait de nom du catalogue
     * @return List<Account> list of Account
     */
    public static List<Account> searchSuppliersByProductInfos(String entityId,String currencyCode,String productName,String catalogName) {
        Set<Id> accountIds = new Set<Id>();
        List<Account> accountList = new List<Account>();

        PAD.debugLogBegin(CLASS_NAME, 'getListBySearchUsingFilters', '[productName , catalogName  ] :' + productName+','+catalogName);
        if(productName == NULL){
            productName = '%';
        }else{productName += '%';productName='%'+productName;}
        if(catalogName == NULL){
            catalogName = '%';
        }else{catalogName += '%';catalogName='%'+catalogName;}

        String soqlQuery = 'SELECT Supplier__c FROM Product__c where CurrencyIsoCode =:currencyCode and Catalog__r.PurchaseFamilyCode__r.EntityCode__c =: entityId and Name LIKE: productName '+
        'and Catalog__r.Title__c LIKE: catalogName ORDER BY Supplier__r.Name LIMIT 500';
        for(Product__c produit : (List<Product__c>)Database.query(soqlQuery) ){
            if(produit.Supplier__c != NULL){
                accountIds.add(produit.Supplier__c);
            }
        }

        Product__c p = [SELECT Name,Supplier__c,Catalog__r.PurchaseFamilyCode__r.EntityCode__c,Catalog__r.Title__c FROM Product__c Limit 1];
        accountList = EM001_Account.getListByIds(accountIds);
        PAD.debugLogEnd(CLASS_NAME, 'searchSuppliersByProductInfos', '[RESULTS] :' + accountList);

        return accountList;
    }


    //pagination
    public static List<Product__c> getListBySearchUsingFiltersByOffset(String entityId,String currencyCode,String productName,String catalogName,String supplierId,Integer v_Offset,Integer v_pagesize) {

        PAD.debugLogBegin(CLASS_NAME, 'getListBySearchUsingFilters', '[productName , catalogName ,supplierId ] :' + productName+','+catalogName+','+supplierId+','+v_Offset+','+v_pagesize);
        List<Product__c> productList = new List<Product__c>();

        if(productName == NULL){
            productName = '%';
        }else{productName += '%';productName='%'+productName;}
        if(catalogName == NULL){
            catalogName = '%';
        }else{catalogName += '%';catalogName='%'+catalogName;}

        String soqlQuery = 'SELECT ' + ALL_FIELDS + ',Supplier__r.name,	Catalog__r.Title__c, Catalog__r.PurchaseFamilyCode__c FROM Product__c where CurrencyIsoCode =:currencyCode and Catalog__r.PurchaseFamilyCode__r.EntityCode__c =: entityId '+
        'and Name LIKE: productName and Catalog__r.Title__c LIKE: catalogName ';
        if(supplierId != NULL && supplierId !=''){
            soqlQuery += 'and Supplier__c =: supplierId ';
        }
        soqlQuery += 'limit :v_pagesize OFFSET :v_Offset';
        productList = new List<Product__c>((List<Product__c>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getListBySearchUsingFilters', '[RESULTS] :' + productList);

        return productList;
    }

    //pagination
    public static Integer countSearchProducts(String entityId,String currencyCode,String productName,String catalogName,String supplierId) {

        PAD.debugLogBegin(CLASS_NAME, 'countSearchProducts', '[productName , catalogName ,supplierId ] :' + productName+','+catalogName+','+supplierId);
        
        if(productName == NULL){
            productName = '%';
        }else{productName += '%';productName='%'+productName;}
        if(catalogName == NULL){
            catalogName = '%';
        }else{catalogName += '%';catalogName='%'+catalogName;}

        String soqlQuery = 'SELECT COUNT() FROM Product__c where CurrencyIsoCode =:currencyCode and Name LIKE: productName '+
        'and Catalog__r.Title__c LIKE: catalogName and Catalog__r.PurchaseFamilyCode__r.EntityCode__c =: entityId ';
        if(supplierId != NULL && supplierId !=''){
            soqlQuery += 'and Supplier__c =: supplierId ';
        }
        Integer searchCount = database.countQuery(soqlQuery);

        PAD.debugLogEnd(CLASS_NAME, 'countSearchProducts', '[RESULTS] :' + searchCount);
        return searchCount;
    }


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Product__c> getListByIds(Set<Id> productIds){
		return [SELECT Id,Name, Catalog__c,Supplier__c,Price__c,Unit__c,ProductType__c, CodeTVA__c
                FROM Product__c WHERE Id IN :productIds];
    }
}