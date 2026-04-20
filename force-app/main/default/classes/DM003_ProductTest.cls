//D&A TECHNOLOGIES
//in progress
@isTest
public with sharing class DM003_ProductTest {
    
    static User testUser;
    static Account acc;
    static Entity__c ent;
    static VATCode__c tva;
    static PurchaseFamilyCode__c cod;
	static Catalog__c cat ;
    static Product__c prod ; 
    static  String productName, catalogName, supplierId,currencyCode;
    static integer v_Offset, v_pagesize;    
    static{
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
       	System.runAs(testUser){

            acc = (Account)TestFactory.createSObject(new Account(CurrencyIsoCode = 'MAD'), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
           
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            cod = (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ),
                                                                   'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            cat = (Catalog__c)TestFactory.createSObject(new Catalog__c(Supplier__c = acc.Id, CurrencyIsoCode = 'MAD',
                                                                       PurchaseFamilyCode__c= cod.Id,Title__c='test' ), 
                                                                    'TestFactoryDefaults.CatalogDefaults',true);
            
            prod = (Product__c)TestFactory.createSObject(new Product__c(Catalog__c = cat.Id, ProductType__c = 'Charge',
                                                                        Name = 'searchKeyWord', 
                                                              Supplier__c = acc.Id, CodeTVA__c = tva.Id ,CurrencyIsoCode='MAD'), 
                                                         'TestFactoryDefaults.ProductDefaults',true);
            productName = 'searchKeyWord'; //extrait du nom du produit 
            catalogName = 'a';
            currencyCode = 'MAD'; 
            supplierId = prod.Supplier__c; 
            v_Offset = 0;
            v_pagesize = 1;
        }

    } 

    @IsTest
    public static void  getAllTest() {
        system.debug('>>> TEST METHOD getAllTest<<<');
        //execute as an admin user : expecting list of one product
        System.runAs(testUser){
        Test.startTest();
        List<Product__c> productList = DM003_Product.getAll();
        Test.stopTest();
        System.assertEquals(productList.size(), 1);
        }
    }
    
    @IsTest
    public static void  getListBySearchKeyNameTest() {
        system.debug('>>> TEST METHOD getListBySearchKeyNameTest<<<');
        //set up test data         
        String searchKeyWord = 'searchKeyWord';
        //execute as an admin user : expecting list of one product with the name 'searchKeyWord'
        System.runAs(testUser){
        	Test.startTest();
            	List<Product__c> productList = DM003_Product.getListBySearchKeyName(searchKeyWord);
            	System.assertEquals(productList.size(), 1);
        	Test.stopTest();
        }
    }
    
    @IsTest
    public static void  getListBySearchUsingFiltersTest() {
        system.debug('>>> TEST METHOD getListBySearchUsingFiltersTest<<<');
        //execute as an admin user : expecting list of one product
        System.runAs(testUser){
        Test.startTest();
        List<Product__c> productList = DM003_Product.getListBySearchUsingFilters(productName,catalogName,supplierId);
        system.debug('productList: ' + prod );
        Test.stopTest();
        System.assertEquals(productList.size(), 0);
        }        
    }
    @IsTest
    public static void  getListBySearchUsingFiltersNullTest() {
    //execute as an admin user : expecting list of one product
        System.runAs(testUser){
        Test.startTest();
        List<Product__c> productList = DM003_Product.getListBySearchUsingFilters(null,null,supplierId);
        system.debug('productList: ' + prod );
        Test.stopTest();
        System.assertEquals(productList.size(), 1);
        }        
    
    }
    
    @IsTest
    public static void  searchSuppliersByProductInfosTest() {
        system.debug('>>> TEST METHOD searchSuppliersByProductInfosTest<<<');
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
        Test.startTest();
        	List<Account> accList = DM003_Product.searchSuppliersByProductInfos(ent.Id,currencyCode,productName,catalogName);
            system.debug('productList: ' + prod );
        Test.stopTest();
        System.assertEquals(accList.size(), 0);
        } 
    }
    @IsTest
    public static void  searchSuppliersByProductInfosNullTest() {
    System.runAs(testUser){
        Test.startTest();
        	List<Account> accList = DM003_Product.searchSuppliersByProductInfos(ent.Id,currencyCode,null,null);
            system.debug('productList: ' + accList );
        Test.stopTest();
        System.assertEquals(accList.size(), 1);
        } 
    }

    @IsTest
    public static void  getListBySearchUsingFiltersByOffsetTest() {
        system.debug('>>> TEST METHOD getListBySearchUsingFiltersTest<<<');
    /*    String currencyCode, productName, catalogName,supplierId;
        Id entityId = prod.Catalog__r.PurchaseFamilyCode__r.EntityCode__c;
        Integer v_Offset, v_pagesize;
        productName = 'searchKeyWord'; //extrait du nom du produit 
        catalogName = 'a';
        currencyCode = 'MAD'; 
        supplierId = prod.Supplier__c;
        v_Offset = 0;
        v_pagesize = 1;*/
        //execute as an admin user : expecting list of one product
        System.runAs(testUser){
        Test.startTest();
        List<Product__c> prodList = DM003_Product.getListBySearchUsingFiltersByOffset(ent.Id,currencyCode,productName,catalogName,supplierId,v_Offset,v_pagesize);
        system.debug('productList: ' + prod );
        Test.stopTest();
        System.assertEquals(prodList.size(), 0);
        }
    }
    @IsTest
    public static void  getListBySearchUsingFiltersByOffsetNullTest() {
            //execute as an admin user : expecting list of one product
          /*  Id entityId = prod.Catalog__r.PurchaseFamilyCode__r.EntityCode__c;
        String currencyCode = 'MAD';
        String supplierId = prod.Supplier__c;
        Integer v_Offset = 0;
        Integer v_pagesize = 1;*/
        System.runAs(testUser){
        Test.startTest();
        	List<Product__c> prodList = DM003_Product.getListBySearchUsingFiltersByOffset(ent.Id,currencyCode,null,null,supplierId,v_Offset,v_pagesize);
            system.debug('productList: ' + prod );
        Test.stopTest();
        System.assertEquals(prodList.size(), 1);
        }
    
    }
    
    @IsTest
    public static void  countSearchProductsTest() {
         system.debug('>>> TEST METHOD countSearchProductsTest<<<');
      /*  String currencyCode, productName, catalogName, supplierId;
        Id entityId = prod.Catalog__r.PurchaseFamilyCode__r.EntityCode__c;
        productName = 'searchKeyWord'; //extrait du nom du produit 
        catalogName = 'a';
        currencyCode = 'MAD'; 
        supplierId = prod.Supplier__c;*/
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
        Test.startTest();
        Integer searchCount = DM003_Product.countSearchProducts(ent.Id,currencyCode,productName,catalogName,supplierId);
        system.debug('productList: ' + prod );
        Test.stopTest();
        System.assertEquals(searchCount == 0 ,true);
        } 
    }
     @IsTest
    public static void  countSearchProductsNullTest() {
        String currencyCode = 'MAD';
        String supplierId = prod.Supplier__c;
        System.runAs(testUser){
        Test.startTest();
        Integer searchCount = DM003_Product.countSearchProducts(ent.Id,currencyCode,null,null,supplierId);
        system.debug('productList: ' + prod );
        Test.stopTest();
        System.assertEquals(searchCount == 1,true);
    
    }
    }
    @IsTest
    public static void  getListByIdsTest() {
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
        Test.startTest();
        List<Product__c> prodList = DM003_Product.getListByIds(new Set<ID>{prod.Id});
        Test.stopTest();
        System.assertEquals(prodList.size(), 1);
        }
    }
    
}