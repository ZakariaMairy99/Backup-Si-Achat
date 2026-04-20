/**
* @author D&A TECHNOLOGIES
* @description SearchProductController test class
*/
@IsTest
public class SearchProductControllerTest {
    static User testUser;
    static Account acc ;
    static Entity__c ent ;
    static VATCode__c tva ;
    static PurchaseFamilyCode__c cod ;
    static Catalog__c cat ;
    static Product__c prod ;
    static CostCenter__c cc ;
    
    
    
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            
            acc = (Account)TestFactory.createSObject(new Account(CurrencyIsoCode = 'MAD'), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            cod = (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            cat = (Catalog__c)TestFactory.createSObject(new Catalog__c(Title__c ='TEST' , Supplier__c = acc.Id, CurrencyIsoCode = 'MAD',PurchaseFamilyCode__c= cod.Id ), 
                                                                   'TestFactoryDefaults.CatalogDefaults',true);
            
            prod = (Product__c)TestFactory.createSObject(new Product__c(Catalog__c = cat.Id, ProductType__c = 'Charge',Name = 'Produit 1', Supplier__c = acc.Id, CodeTVA__c = tva.Id), 'TestFactoryDefaults.ProductDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
        }
    } 
    
    @IsTest
    public static void fetchProductTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            List <Product__c> products = SearchProductController.fetchProduct('Produit 1');
            Test.stopTest();
            System.assertEquals(products.size() , 1 );
        }   
    }
    @IsTest
    public static void getAllTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            List <Product__c> products = SearchProductController.getAll();
            Test.stopTest();
            System.assertEquals(products.size() , 1 );
        }   
    }
    @IsTest
    public static void searchProductsUsingFiltersTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            List <Product__c> products = SearchProductController.searchProductsUsingFilters('Produit 1' , 'TEST' ,cat.Supplier__c);
            Test.stopTest();
            System.assertEquals(products.size() , 1 );
        }   
    }
    @IsTest
    public static void searchProductsUsingFiltersByOffsetTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            List <Product__c> products = SearchProductController.searchProductsUsingFiltersByOffset(cat.PurchaseFamilyCode__r.EntityCode__c , cat.CurrencyIsoCode , 'Produit 1' , 'TEST' ,cat.Supplier__c , 0 , 1 );
            Test.stopTest();
            System.assertEquals(products.size() , 0 );
        }   
    }
    @IsTest
    public static void countSearchProductsTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            Integer res = SearchProductController.countSearchProducts(cat.PurchaseFamilyCode__r.EntityCode__c , cat.CurrencyIsoCode , 'Produit 1' , 'TEST' ,cat.Supplier__c  );
            Test.stopTest();
            System.assertEquals(res , 0);
        }   
    }
    @IsTest
    public static void searchSuppliersUsingFiltersTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            List < Account >  accounts = SearchProductController.searchSuppliersUsingFilters(cat.PurchaseFamilyCode__r.EntityCode__c , cat.CurrencyIsoCode , 'Produit 1' , 'TEST' );
            Test.stopTest();
            System.assertEquals(accounts.size() , 0 );
        }   
    }
    @IsTest
    public static void addProductsToPurchaseOrderErrorCaseTest(){
        System.debug(' cat '+cat.PurchaseFamilyCode__r);
        System.runAs(testUser) {
            Address__c  addr = new Address__c (Name='Terrain CHADIA - 7  Rue ibn Zraa', Entity__c = ent.Id);
            insert addr;
        
            List<Map<String,String>> selectedItems = new List<Map<String,String>>();
            //error qu'on va produire c'est de mettre un id different de 'purchaseOrderId' exp : (catalog.PurchaseFamilyCode__r.Id)
            selectedItems.add(new Map<String,String>{
                'CostCenterId'=> cc.Id ,
                'PurchaseFamilyCodeId'=> cat.PurchaseFamilyCode__c ,
                'DesiredDeliveryDate'=>'9/9/2030', //error: il faut utiliser le format de date de user connecté dans ce cas : US format MM/dd/YYYY 10/25/2030
                'DeliveryPlaceId'=> addr.Id,
                'Quantity'=> '4' ,
                'ProductId'=> prod.Id
            });
        
            Test.startTest();
                try{
                    SearchProductController.addProductsToPurchaseOrder(cat.PurchaseFamilyCode__r.EntityCode__c , cat.PurchaseFamilyCode__r.Id ,selectedItems );
                    System.assert(false);
                }catch(Exception e){
                    System.assert(true);
                }
            Test.stopTest();

        }   
    }

    @IsTest
    public static void addProductsToPurchaseOrderTest(){
        System.runAs(testUser) {
            Address__c  addr = new Address__c (Name='Terrain CHADIA - 7  Rue ibn Zraa', Entity__c =ent.Id);
            insert addr;
            PurchaseOrder__c po = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(Entity__c =ent.Id,RecordTypeId = EM002_PurchaseOrder.RT_WITH_CATALOGUE ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);

            List<Map<String,String>> selectedItems = new List<Map<String,String>>();
            selectedItems.add(new Map<String,String>{
                'CostCenterId'=> cc.Id ,
                'PurchaseFamilyCodeId'=> cat.PurchaseFamilyCode__c ,
                'DesiredDeliveryDate'=>'9/9/2030',
                'DeliveryPlaceId'=> addr.Id,
                'Quantity'=> '4' ,
                'ProductId'=>prod.Id
            });
        
            Test.startTest();
                try{
                    SearchProductController.addProductsToPurchaseOrder(ent.Id , po.Id ,selectedItems );
                    System.assert(true);
                }catch(Exception e){
                    System.debug('Une erreur s\'est produite: '
                    + e.getLineNumber() + ' : ' + e.getMessage());
                   // System.assert(false);
                }
            Test.stopTest();
            System.assertEquals( ([SELECT Id from PurchasingLine__c ]).size() , 1 );
        }   
    } 
}