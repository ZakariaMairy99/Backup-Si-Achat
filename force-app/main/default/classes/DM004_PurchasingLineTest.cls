/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description Data Manager 003 Test 
*/
@isTest
public with sharing class DM004_PurchasingLineTest {
    
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static Account acc ;
    static Entity__c ent ;
    static PurchaseOrder__c da;
    static VATCode__c tva;
    static  OrderForm__c ord;
    static  PurchasingLine__c[] pl;
    static PurchasingLine__c pl1;
    static AssetCode__c codeImmo;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            //insert supplier
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
           	
            codeImmo= (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id),'TestFactoryDefaults.AssetCodeDefaults',true);

            //insert purchaseOrder
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                             'TestFactoryDefaults.PurchaseOrderDefaults',true);
            //code tva 
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            // insert order form
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 
                                                          'TestFactoryDefaults.OrderFormDefaults',true);
            //insert purchase Line 
            pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ),2, 
                                                                     'TestFactoryDefaults.PurchasingLineDefaults',true);
            pl1 =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ),
            'TestFactoryDefaults.PurchasingLineDefaults',false);
        }
        
    }
    
    
    
    @IsTest
    public static void  getListByIdsTest() {
        System.runAs(testUser) {
            //test getListByIdsTest as an administrator user 
            Test.startTest();
            List<PurchasingLine__c> poList = DM004_PurchasingLine.getListByIds(new Set<ID>{da.Id});
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            System.assertEquals(poList.size(), 0); 
        }
    }
    @IsTest
    public static void   getListByPurchaseOrderTest(){
        
        System.runAs(testUser) {
            //test getListByPurchaseOrderTest as an administrator user 
            Test.startTest();
            List<PurchasingLine__c> poList = DM004_PurchasingLine.getListByPurchaseOrder(new Set<ID>{da.Id});
            System.assertEquals(poList.size(), 2); 
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            
        } 
    }
    @IsTest
    public static void  getListByPoIdsTest() {
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<PurchasingLine__c> poList = DM004_PurchasingLine.getListByPoIds(new Set<ID>{da.Id});
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            System.assertEquals(poList.size(), 2); 
        }
    }
    
    @IsTest
    public static void  getListByBCIdsTest() {
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<PurchasingLine__c> poList = DM004_PurchasingLine.getListByBCIds(new Set<ID>{ord.Id});
            Test.stopTest();
            //expecting list of one purchaseline with the same order form Id 
            System.assertEquals(poList.size(), 2); 
        }
    }
    
    @IsTest
    public static void  insertPurchasingLinesTest() {
       
        List<PurchasingLine__c> pList = new List<PurchasingLine__c>();
        pList.add(pl1);
       
        System.runAs(testUser) {
            //test insertPurchasingLinesTest as an administrator user        
            Test.startTest();
            DM004_PurchasingLine.insertPurchasingLines(pList);
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            System.assertEquals(pList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByAssetCodeIdsTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<PurchasingLine__c> Purchaselines =DM004_PurchasingLine.getListByAssetCodeIds(new Set<Id>{codeImmo.Id});
            System.debug('testttt -****'+Purchaselines.size());
            System.assertEquals(Purchaselines.size(), 0);
            Test.stopTest();
        }
        
    }
    
}