/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description Entity Manager 003 - Gestion de l'objet Product  
*/
public with sharing class EM003_Product {
    
    
    /**
    * @description Method to extract a list of accounts' ID
    * @param listAccount : the list of products
    * @return List<Id> list of accounts' Id
    */
    public static List<Product__c> getListBySearchKeyName(String searchKeyWord){                                            
        return DM003_Product.getListBySearchKeyName(searchKeyWord);
    }
    
    public static List<Product__c> getAll(){                                            
        return DM003_Product.getAll();
    }

    public static List<Product__c> getListBySearchUsingFilters(String productName,String catalogName,String supplierId){                                            
        return DM003_Product.getListBySearchUsingFilters(productName,catalogName,supplierId);
    }

    public static List<Account> searchSuppliersByProductInfos(String entityId,String currencyCode,String productName,String catalogName){                                            
        return DM003_Product.searchSuppliersByProductInfos(entityId,currencyCode,productName,catalogName);
    }

    //pagination
    public static List<Product__c> getListBySearchUsingFiltersByOffset(String entityId,String currencyCode,String productName,String catalogName,String supplierId,Integer v_Offset,Integer v_pagesize ){
         return DM003_Product.getListBySearchUsingFiltersByOffset(entityId,currencyCode,productName,catalogName,supplierId,v_Offset,v_pagesize);
    }

    //pagination
    public static Integer countSearchProducts(String entityId,String currencyCode,String productName,String catalogName,String supplierId){
         return DM003_Product.countSearchProducts(entityId,currencyCode,productName,catalogName,supplierId);
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Product__c> getListByIds(Set<Id> productIds){
        return DM003_Product.getListByIds(productIds);
      }

}