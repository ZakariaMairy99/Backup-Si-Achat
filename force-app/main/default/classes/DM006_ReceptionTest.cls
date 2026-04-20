/**
 * @author D&A TECHNOLOGIES
 * @date Création 

 */
@isTest
public with sharing class DM006_ReceptionTest {

    static User testUser;
    static Account acc;
    static Entity__c ent;
    static PurchaseOrder__c da;
    static OrderForm__c ord;
    static Reception__c rec;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = EM002_PurchaseOrder.RT_HORS_CATALOGUE , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(CurrencyIsoCode='MAD',Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
            rec = (Reception__c)TestFactory.createSObject(new Reception__c(CurrencyIsoCode='MAD',purchaseOrder__c = da.Id, OrderForm__c = ord.Id ), 'TestFactoryDefaults.ReceptionDefaults',true);
        }
    } 
    
    @IsTest
    public static void  getListByIdsTest() {
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        	List<Reception__c> recList = DM006_Reception.getListByIds(new Set<ID>{rec.Id});
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            System.assertEquals(recList.size(), 1); 
         }
    }
    
     @IsTest
    public static void  getListByPoIdsTest() {
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        	    List<Reception__c> poList = DM006_Reception.getListByPoIds(new Set<ID>{da.Id});
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            System.assertEquals(poList.size(), 1); 
         }
    }
    
    @IsTest
    public static void  getListByOfIdsTest() {
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
            	List<Reception__c> poList = DM006_Reception.getListByOfIds(new Set<ID>{ord.Id});
            Test.stopTest();
            //expecting list of one reception with the same order form Id 
            System.assertEquals(poList.size(), 1); 
         }
    }
    
    //add filter
    @IsTest
    public static void  getListByOfIdsByFilterTest() {
        String filter = 'CurrencyIsoCode =\'MAD\'';
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	    List<Reception__c> poList = DM006_Reception.getListByOfIdsByFilter(new Set<ID>{ord.Id}, filter);
            Test.stopTest();
            //expecting list of one reception with the same order form Id 
            System.assertEquals(poList.size(), 1); 
         }
    }


    @IsTest
    public static void  getTotalAmountTTCTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
               Decimal amountTTC = DM006_Reception.getTotalAmountTTC( rec.Id );
            Test.stopTest();
            //expecting list of one reception with the same order form Id 
            System.assertEquals(amountTTC >= 0 , true );
        }
    }   
 
    @IsTest
     public static void getNotifactionActionTest(){
        String sObjectApiName=EM006_Reception.SOBJECT_API_NAME;
        System.runAs(testUser) {
             //test getNotifactionActionTest as an administrator user 
            Test.startTest();
                String query = DM006_Reception.getNotifactionAction(sObjectApiName);
            Test.stopTest();
            //expecting list of one reception with the same order form Id 
            System.assertEquals( query != '', true );
        }
    }
   
}