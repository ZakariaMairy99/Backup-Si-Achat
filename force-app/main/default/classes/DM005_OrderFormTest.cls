/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description : Test class for the Data manger of the Purchase Order
*/ 
@isTest
public with sharing class DM005_OrderFormTest {
	
    static User testUser;
    static Account acc;
    static PurchaseOrder__c da;
    static OrderForm__c ord;    
    static{
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
        //insert Supplier
         acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
        //insert PurchaseOrder__c
         da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
        // insert order form
         ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
        }
    }
    
    @IsTest
    public static void  getListByIdsTest() {
         
        System.runAs(testUser){
            //execute as an admin user : expecting list of one order form
            Test.startTest();
        	List<OrderForm__c> orderFormList = DM005_OrderForm.getListByIds(new Set<ID>{ord.Id});
            System.assertEquals(orderFormList.size(), 1);
        Test.stopTest();
        }
    }
}