/**
 * @author D&A TECHNOLOGIES
 * @date Création 

 * @description
 */
@isTest
public class EM007_ReceptionLineTest {
	
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static Account acc;
    static Entity__c ent;
    static PurchaseOrder__c da;
    static OrderForm__c ord;
    static VATCode__c tva;
    static PurchasingLine__c pl;
    static Reception__c rec;
    static ReceptionLine__c[] recLineList;   
        
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
         System.runAs(testUser) {
        //insert Supplier
         acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
        //insert entity
         ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
        //insert PurchaseOrder__c
         da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                          'TestFactoryDefaults.PurchaseOrderDefaults',true);
        // insert order form
         ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
        //code tva 
         tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
        //insert purchase Line 
         pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ), 
                                                                             'TestFactoryDefaults.PurchasingLineDefaults',true);
        //insert reception
    	 rec = (Reception__c)TestFactory.createSObject(new Reception__c(purchaseOrder__c = da.Id, OrderForm__c = ord.Id ,Status__c= 'En cours de création' ), 'TestFactoryDefaults.ReceptionDefaults',true);
        
        //insert receptionLine
         recLineList =  (ReceptionLine__c[])TestFactory.createSObjectList(new ReceptionLine__c(Reception__c = rec.Id, PurchasingLine__c =pl.Id ),2, 'TestFactoryDefaults.ReceptionDefaults',true);
        }
    } 
    
     @IsTest
    public static void  getMapByRecpIdsTest() {
        System.runAs(testUser) {
	    	//test getMapByRecpIdsTest as an administrator user 
	    	Test.startTest();
        	Map<Id,list<ReceptionLine__c>> recMap = EM007_ReceptionLine.getMapByRecpIds(new Set<ID>{rec.Id});
            Test.stopTest();
            //expecting list of one receptionLine
            System.assertEquals(recMap.size(), 1); 
         }
    }
    
}