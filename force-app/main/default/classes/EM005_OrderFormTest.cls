//D&A TECHNOLOGIES
//in progress
@isTest
public class EM005_OrderFormTest {
    
    static User testUser;
    static Account acc;
    static PurchaseOrder__c da;
    static OrderForm__c ord ;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            //insert Supplier
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert PurchaseOrder__c
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
                        
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(Entity__c =  ent.Id), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
        }
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        //execute as an admin user : expecting list of one order form 
        System.runAs(testUser){
            Test.startTest();
            List<OrderForm__c> orderFormList = EM005_OrderForm.getListByIds(new Set<ID>{ord.Id});
            System.assertEquals(orderFormList.size(), 1);
            Test.stopTest();
        }
    }    
    
    @IsTest
    public static void  getMapByIdsTest() {
        //set up test data
        //execute as an admin user : expecting list of one order form 
        System.runAs(testUser){
            Test.startTest();
            map<Id,OrderForm__c> orderFormMap = EM005_OrderForm.getMapByIds(new Set<ID>{ord.Id});
            System.assertEquals(orderFormMap.size(), 1);
            Test.stopTest();
        }
    }
    
}