/**
 * @author D&A TECHNOLOGIES
 * @date Modification
 */
@isTest
public class SM002_StatusManagementTest {
    
    static User testUser;
    static PurchaseOrder__c[] da;
    static OrderForm__c[] ord;
    static Reception__c[] recList;
    static{
        //Create a user with admin profile
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            //insert Supplier
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
            da = (PurchaseOrder__c[])TestFactory.createSObjectList(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = EM002_PurchaseOrder.RT_HORS_CATALOGUE , Entity__c = ent.Id), 
                                                                              4, 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
            ord = (OrderForm__c[])TestFactory.createSObjectList(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da[0].Id ),6 ,'TestFactoryDefaults.OrderFormDefaults',true);
            //code tva 
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            //insert purchase Line 
            PurchasingLine__c pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da[0].Id , TVACode__c = tva.Id, OrderForm__c = ord[0].Id,	Entity__c = ent.Id ), 
                                                                                 'TestFactoryDefaults.PurchasingLineDefaults',true);
            //insert reception
    	    recList = (Reception__c[])TestFactory.createSObjectList(new Reception__c(purchaseOrder__c = da[0].Id, OrderForm__c = ord[0].Id,CloseOrder__c = true,Status__c = 'En cours de création' ),8, 'TestFactoryDefaults.ReceptionDefaults',true);
            
            //insert receptionLine
            TestFactory.createSObjectList(new ReceptionLine__c(Reception__c = recList[0].Id, PurchasingLine__c =pl.Id  ),5, 'TestFactoryDefaults.ReceptionLineDefaults',true);
            
            for(Reception__c recp : recList){
                recp.Status__c=  EM006_Reception.STATUS_BEING_VALIDATED;
            }
            ObjectUtils.updateByPassingValidation(recList);
        }
    }
    
    @IsTest
    public static void  updateRecpLinesWhenRecpIsClosedTest() {
        System.runAs(testUser){
	    	//test getMapByRecpIdsTest as an administrator user 
	    	Test.startTest();
        		SM002_StatusManagement.updateRecpLinesWhenRecpIsClosed(new Set<ID>{recList.get(0).Id});
            Test.stopTest();
            //expecting list of one receptionLine
            //System.assertEquals(recMap.size(), 1); 
         }
    }
    
	//updatePoStatusWhenRecpIsValidatedTest for Po Partially Received
    @IsTest
    public static void  updatePoStatusWhenRecpIsValidatedTest() {
        System.runAs(testUser) {
        	Map<Id,PurchaseOrder__c> mapPo = new Map<Id,PurchaseOrder__c>(da);
			Set<ID> setPo = new Set<ID>();
			setPo = mapPo.keySet();
        	Reception__c rec = recList.get(2);
        	rec.CloseOrder__c = false;
            ObjectUtils.updateByPassingValidation(rec);
	    	Test.startTest();
        		SM002_StatusManagement.updatePoStatusWhenRecpIsValidated(setPo);
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            //System.assertEquals(poMap.size(), 1); 
         }
    }
    
    //updatePoStatusWhenRecpIsValidatedTest for Po Totally Received
    @IsTest
    public static void  updatePoStatusWhenRecpIsValidatedTest2() {
        //set up test data
        Map<Id,PurchaseOrder__c> mapPo = new Map<Id,PurchaseOrder__c>(da);
		Set<ID> setPo = new Set<ID>();
		setPo = mapPo.keySet();
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        		SM002_StatusManagement.updatePoStatusWhenRecpIsValidated(setPo);
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            //System.assertEquals(poMap.size(), 1); 
         }
    }
    
    //updateOfStatusWhenRecpIsValidated for Po Partially Received
    @IsTest
    public static void  updateOfStatusWhenRecpIsValidated() {
        //set up test data
        System.runAs(testUser) {
        Map<Id,OrderForm__c> mapPo = new Map<Id,OrderForm__c>(ord);
		Set<ID> setPo = new Set<ID>();
		setPo = mapPo.keySet();
        Reception__c rec = recList.get(2);
        rec.CloseOrder__c = false;
        ObjectUtils.updateByPassingValidation(rec);
	    	Test.startTest();
        		SM002_StatusManagement.updateOfStatusWhenRecpIsValidated(setPo);
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            //System.assertEquals(poMap.size(), 1); 
         }
    }
    
    //updatePoStatusWhenRecpIsValidatedTest for Po Totally Received
    @IsTest
    public static void  updateOfStatusWhenRecpIsValidated2() {
        //set up test data
        Map<Id,OrderForm__c> mapPo = new Map<Id,OrderForm__c>(ord);
		Set<ID> setPo = new Set<ID>();
		setPo = mapPo.keySet();
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        		SM002_StatusManagement.updateOfStatusWhenRecpIsValidated(setPo);
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            //System.assertEquals(poMap.size(), 1); 
         }
    }
}