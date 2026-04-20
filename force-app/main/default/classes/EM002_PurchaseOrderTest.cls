/** 
* @author D&A TECHNOLOGIES
* @date Création
* @description : Test class for the Entity manger of the Purchase Order
* 
*/ 
@isTest
public class EM002_PurchaseOrderTest {
    
    static User testUser;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    
    
    @IsTest
    public static void  getListByIdsTest() {
        system.debug('>>> TEST METHOD getListByIdsTest<<<');
        System.runAs(testUser){
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            //set up test data         
            PurchaseOrder__c acc = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( Entity__c = ent.Id), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            //execute
            Test.startTest();
            List<PurchaseOrder__c> poList = EM002_PurchaseOrder.getListByIds(new Set<ID>{acc.Id});
            Test.stopTest();
            System.assertEquals(poList.size(), 1); 
        }
    }   
    @IsTest
    public static void  getTotalAmountTTCTest() {
        system.debug('>>> TEST METHOD getTotalAmountTTCTest<<<');
        //set up test data         
        System.runAs(testUser){
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            //set up test data         
            PurchaseOrder__c acc = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( Entity__c = ent.Id), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Test.startTest();
            Decimal dc  = EM002_PurchaseOrder.getTotalAmountTTC(acc.Id);
            Test.stopTest();
            System.assertEquals(dc,0.00); 
        }
    }  
    @IsTest
    public static void  getRecordTypeByRecordIdTest() {
        system.debug('>>> TEST METHOD getRecordTypeByRecordIdTest<<<');
        //set up test data         
        System.runAs(testUser){
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            //set up test data         
            PurchaseOrder__c acc = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( Entity__c = ent.Id), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Test.startTest();
            PurchaseOrder__c po  = EM002_PurchaseOrder.getRecordByTypeRecordId(acc.Id);
            List<PurchaseOrder__c> polist=new List<PurchaseOrder__c>();
            polist.add(po);
            Test.stopTest();
            System.assertEquals(polist.size(),1); 
        }
    }  
}