/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description Entity Manager 004 Test 
*/
@isTest
public class EM004_PurchasingLineTest {
	static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static{
    	//Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }
    
    @testSetup static void setup() {
        System.runAs(testUser) {
        //insert supplier
        Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
        //insert entity
        Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
        //insert purchaseOrder
    	PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                          'TestFactoryDefaults.PurchaseOrderDefaults',true);
        //code tva 
        VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
        // insert order form
        OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 
                                                                   'TestFactoryDefaults.OrderFormDefaults',true);
        //insert purchase Line 
        PurchasingLine__c[] plList = (PurchasingLine__c[])TestFactory.createSObjectList(
                                                                new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ),2,
                                                                 'TestFactoryDefaults.PurchasingLineDefaults', true);
        
        }       
    }
    
    @IsTest
    public static void  getListByIds() {
        //set up test data
        Id daId = [SELECT Id FROM PurchasingLine__c LIMIT 1].Id;
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        	List<PurchasingLine__c> poList = EM004_PurchasingLine.getListByIds(new Set<ID>{daId});
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            System.assertEquals(poList.size(), 1); 
         }
    }
    
    @IsTest
    public static void  getListPoIdTest() {
        //set up test data
        Id daId = [SELECT Id FROM PurchaseOrder__c LIMIT 1].Id;
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        	List<PurchasingLine__c> poList = EM004_PurchasingLine.getListPoId(new Set<ID>{daId});
            Test.stopTest();
            //expecting list of two purchaseline with the same Purchase Order 
            System.assertEquals(poList.size(), 2); 
         }
    }
    
    @IsTest
    public static void  getMapByPoAndProviderIdsTest() {
        //set up test data
        Id daId = [SELECT Id FROM PurchaseOrder__c LIMIT 1].Id;
        Map<String,list<PurchasingLine__c>> poMap = new Map<String,list<PurchasingLine__c>>();
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        		poMap = EM004_PurchasingLine.getMapByPoAndProviderIds(new Set<ID>{daId});
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            System.assertEquals(poMap.size(), 1); 
         }
    }
    
    @IsTest
    public static void  getListByBCIdsTest() {
        //set up test data
       	Id ofId = [SELECT Id FROM OrderForm__c LIMIT 1].Id;
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	List<PurchasingLine__c> poList = EM004_PurchasingLine.getListByBCIds(new Set<ID>{ofId});
            Test.stopTest();
            //expecting list of two purchaseline with the same order form Id 
            System.assertEquals(poList.size(), 2); 
         }
    }
    
    @IsTest
    public static void  getMapByBCIdsTest() {
        //set up test data
        Id ofId = [SELECT Id FROM OrderForm__c LIMIT 1].Id;
        Map<Id,list<PurchasingLine__c>> poMap = new Map<Id,list<PurchasingLine__c>>();
        List<PurchasingLine__c> plList = DM004_PurchasingLine.getListByBCIds(new Set<ID>{ofId});
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        	 poMap = EM004_PurchasingLine.getMapByBCIds(new Set<ID>{ofId}); 
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            System.assertEquals(poMap.size(), 1); 
         }
    }
    
    @IsTest
    public static void  insertPurchasingLinesTest() {
        //set up test data
        PurchasingLine__c pl = new PurchasingLine__c();
        pl.PurchaseOrder__c = [SELECT Id fROM PurchaseOrder__c].Id;
        pl.TVACode__c = [SELECT Id fROM VATCode__c].Id;
        pl.OrderForm__c = [SELECT Id fROM OrderForm__c].Id;
        pl.Entity__c = [SELECT Id FROM Entity__c].Id;
        List<PurchasingLine__c> pList = new List<PurchasingLine__c>(); 
        pList.add(pl);
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        		EM004_PurchasingLine.insertPurchasingLines(pList);
            Test.stopTest();
            //expecting list of one purchaseline with the same Purchase Order 
            
            System.assertEquals(pList.size(), 1); 
         }
    }
}