/** 
* @author D&A TECHNOLOGIES
* @date Création 

* @description Entity Manager 003 Test 
*/
@IsTest
public with sharing class EM003_ProductTest {
    static User testUser;
    static Account acc;
    static Entity__c ent;
    static VATCode__c tva;
    static PurchaseFamilyCode__c cod ;
    static Catalog__c cat;
    static Product__c prod;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;	
        System.runAs(testUser){
            //insert Supplier
             acc = (Account)TestFactory.createSObject(new Account(CurrencyIsoCode = 'MAD'), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
             ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //code tva 
             tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            //insert purchase family code
             cod = (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c( EntityCode__c = ent.Id), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            //insert catalog
             cat = (Catalog__c)TestFactory.createSObject(new Catalog__c(Supplier__c = acc.Id, CurrencyIsoCode = 'MAD',PurchaseFamilyCode__c= cod.Id ), 
                                                                   'TestFactoryDefaults.CatalogDefaults',true);
            //insert product
             prod = (Product__c)TestFactory.createSObject(new Product__c(Catalog__c = cat.Id, ProductType__c = 'Charge',Name = 'searchKeyWord', Supplier__c = acc.Id, CodeTVA__c = tva.Id ), 'TestFactoryDefaults.ProductDefaults',true);
        }
    } 
    
    
    @IsTest
    public static void  getAllTest() {
        System.runAs(testUser){
            Test.startTest();
            List<Product__c> productList = EM003_Product.getAll();
            Test.stopTest();
            System.assertEquals(productList.size(), 1);
        }
    }
    
  @IsTest
    public static void  getListBySearchKeyNameTest() {
        system.debug('>>> TEST METHOD getListBySearchKeyNameTest<<<');
        String searchKeyWord = 'searchKeyWord';
        //execute as an admin user : expecting list of one product with the name 'searchKeyWord'
        System.runAs(testUser){
            Test.startTest();
            List<Product__c> productList = EM003_Product.getListBySearchKeyName(searchKeyWord);
            System.assertEquals(productList.size(), 1);
            Test.stopTest();
        }
    }
    
  @IsTest
    public static void  getListBySearchUsingFiltersTest() {
        system.debug('>>> TEST METHOD getListBySearchUsingFiltersTest<<<');
        
        System.runAs(testUser){
        String productName, catalogName, supplierId;
        productName = 'searchKeyWord'; //extrait du nom du produit 
        catalogName = 'a';
        supplierId = prod.Supplier__c; //supplier Id
            Test.startTest();
            List<Product__c> productList = EM003_Product.getListBySearchUsingFilters(productName,catalogName,supplierId);
            system.debug('productList: ' + prod );
            Test.stopTest();
            System.assertEquals(productList.size(), 1);
        }        
    }
    
  @IsTest
    public static void  searchSuppliersByProductInfosTest() {
        system.debug('>>> TEST METHOD searchSuppliersByProductInfosTest<<<');
        String currencyCode, productName, catalogName;
        productName = 'searchKeyWord'; //extrait du nom du produit 
        catalogName = 'a';
        currencyCode = 'MAD'; 
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
            Test.startTest();
            List<Account> accList = EM003_Product.searchSuppliersByProductInfos(ent.Id,currencyCode,productName,catalogName);
            system.debug('productList: ' + prod );
            Test.stopTest();
            System.assertEquals(accList.size(), 1);
        } 
    }
    
  @IsTest
    public static void  getListBySearchUsingFiltersByOffsetTest() {
        system.debug('>>> TEST METHOD getListBySearchUsingFiltersTest<<<');
        String currencyCode, productName, catalogName,supplierId;
        Integer v_Offset, v_pagesize;
        productName = 'searchKeyWord'; //extrait du nom du produit 
        catalogName = 'a';
        currencyCode = 'MAD'; 
        v_Offset = 0;
        v_pagesize = 1;
        //execute as an admin user : expecting list of one product
        System.runAs(testUser){
            Test.startTest();
            List<Product__c> prodList = EM003_Product.getListBySearchUsingFiltersByOffset(ent.Id,currencyCode,productName,catalogName,acc.Id,v_Offset,v_pagesize);
            Test.stopTest();
            System.assertEquals(prodList.size(), 1);
        }
    }
    
  @IsTest
    public static void  countSearchProductsTest() {
        system.debug('>>> TEST METHOD countSearchProductsTest<<<');

        String currencyCode, productName, catalogName, supplierId;
        productName = 'searchKeyWord'; //extrait du nom du produit 
        catalogName = 'a';
        currencyCode = 'MAD'; 
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
            Test.startTest();
            Integer searchCount = EM003_Product.countSearchProducts(ent.Id,currencyCode,productName,catalogName,acc.Id);
            system.debug('productList: ' + prod );
            Test.stopTest();
            System.assertEquals(searchCount == 1 ,true);
        } 
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        System.runAs(testUser){
            Test.startTest();
            List<Product__c> prodList = EM003_Product.getListByIds(new Set<ID>{prod.Id});
            Test.stopTest();
            System.assertEquals(prodList.size(), 1);
        }
    }
}