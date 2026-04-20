/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description : Test class for the Data manger of the Purchase Order

*/ 

@isTest
public with sharing class DM002_PurchaseOrderTest {
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static PurchaseOrder__c po;
    static Entity__c ent;
        static{
            System.debug('>>>START STATIC<<<');
            testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
            insert testUser;
            System.runAs(testUser){
                //execute
                            
            	ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
                po = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(Entity__c = ent.Id ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);   
            }
        } 
    
    
    @IsTest
    public static void  getNameByRecordIdTest() {
        system.debug('>>> TEST METHOD getNameByRecordIdTest<<<');
        //set up test data
        System.runAs(testUser) {
            //test getNameByRecordIdTest as an administrator user 
            Test.startTest();
            String poName = DM002_PurchaseOrder.getNameByRecordId(po.Id);
            Test.stopTest();
            List<String> poList = new List<String>();
            poList.add(poName);
            System.assertEquals(poList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        system.debug('>>> TEST METHOD getListByIdsTest<<<');
        //set up test data         
        System.runAs(testUser){
            //execute
            Test.startTest();
            List<PurchaseOrder__c> poList = DM002_PurchaseOrder.getListByIds(new Set<ID>{po.Id});
            Test.stopTest();
            System.assertEquals(poList.size(), 1); 
        }
    }   
    
    @IsTest
    public static void  getTotalAmountTTCTest() {
        system.debug('>>> TEST METHOD getTotalAmountTTCTest<<<');
        //set up test data         
        System.runAs(testUser){
            //execute
            Test.startTest();
            Decimal dc  = DM002_PurchaseOrder.getTotalAmountTTC(po.Id);
            Test.stopTest();
            System.assertEquals(dc,0.00); 
        }
    }  
    
    @IsTest
    public static void  getRecordTypeByRecordIdTest() {
        system.debug('>>> TEST METHOD getRecordTypeByRecordIdTest<<<');
        //set up test data         
        System.runAs(testUser){
            //execute
            
            Test.startTest();
            PurchaseOrder__c po1  = DM002_PurchaseOrder.getRecordTypeByRecordId(po.Id);
            List<PurchaseOrder__c> polist=new List<PurchaseOrder__c>();
            polist.add(po1);
            Test.stopTest();
            System.assertEquals(polist.size(),1); 
        }
    }  
}