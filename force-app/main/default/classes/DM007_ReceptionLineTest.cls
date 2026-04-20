/**
 * @author D&A TECHNOLOGIES
 * @date Création 

 * @description
 */
@isTest
public with sharing class DM007_ReceptionLineTest {
	
    static User testUser;
    static  Account acc;
    static Entity__c ent;
    static PurchaseOrder__c da;
    static OrderForm__c ord;
    static VATCode__c tva ;
    static PurchasingLine__c pl;
    static Reception__c rec;
    static ReceptionLine__c recLine ;
    static{
        //Create a user with admin profile
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            //insert Supplier
             acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
             ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
             da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = EM002_PurchaseOrder.RT_HORS_CATALOGUE , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
             ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
            //code tva 
             tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            //insert purchase Line 
             pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ), 
                                                                                 'TestFactoryDefaults.PurchasingLineDefaults',true);
            //insert reception
    	     rec = (Reception__c)TestFactory.createSObject(new Reception__c(purchaseOrder__c = da.Id, OrderForm__c = ord.Id ,Status__c= 'En cours de création'), 'TestFactoryDefaults.ReceptionDefaults',true);
            //insert receptionLine
             recLine = (ReceptionLine__c)TestFactory.createSObject(new ReceptionLine__c(Reception__c = rec.Id, PurchasingLine__c =pl.Id), 'TestFactoryDefaults.ReceptionLineDefaults',true);
    	}

    } 
    
    
     @IsTest
    public static void  getListByReceptionIdsTest() {
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	List<ReceptionLine__c> poList = DM007_ReceptionLine.getListByReceptionIds(new Set<ID>{rec.Id});
            Test.stopTest();
            //expecting list of one receptionLine with the same order form Id 
            System.assertEquals(poList.size(), 1); 
         }
    }
}