/** 
* @author D&A TECHNOLOGIES
* @date Création 

* @description Entity Manager 003 Test 
*/
@isTest
public class EM006_ReceptionTest {
    
	static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static Account acc ;
    static Entity__c ent;
    static PurchaseOrder__c da;   
    static OrderForm__c ord;
    static Reception__c rec;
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
        //insert reception
    	 rec = (Reception__c)TestFactory.createSObject(new Reception__c(purchaseOrder__c = da.Id, OrderForm__c = ord.Id ),'TestFactoryDefaults.ReceptionDefaults',true);
        }
      
    } 
    
    
    
    @IsTest
    public static void  getMapByPoIdsTest() {
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        	Map<Id, List<Reception__c>> poMap = EM006_Reception.getMapByPoIds(new Set<ID>{da.Id});
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            System.assertEquals(poMap.size(), 1); 
         }
    }
    
    @IsTest
    public static void  getListByOfIdsTest() {
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	List<Reception__c> poList = EM006_Reception.getListByOfIds(new Set<ID>{ord.Id});
            Test.stopTest();
            //expecting list of two reception with the same order form Id 
            System.assertEquals(poList.size(), 1); 
         }
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        System.runAs(testUser) {
	    	//test getListByPoIdsTest as an administrator user 
	    	Test.startTest();
        	List<Reception__c> recList = EM006_Reception.getListByIds(new Set<ID>{rec.Id});
            Test.stopTest();
            //expecting list of one reception with the same Purchase Order 
            System.assertEquals(recList.size(), 1); 
         }
    }
    
   	@IsTest
    public static void  getMapByOfIdsTest() {
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	 Map<Id, List<Reception__c>> poMap = EM006_Reception.getMapByOfIds(new Set<ID>{ord.Id});
            Test.stopTest();
            //expecting list of one reception with the same order form Id 
            System.assertEquals(poMap.size(), 1); 
         }
    }
    
    //add filter
    @IsTest
    public static void  getListByOfIdsByFilterTest() {
        String filter = '';
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	List<Reception__c> poList = EM006_Reception.getListByOfIdsByFilter(new Set<ID>{ord.Id}, filter);
            Test.stopTest();
            //expecting list of two reception with the same order form Id 
            System.assertEquals(poList.size(), 1); 
         }
    }
     @IsTest
    public static void getNotifactionActionTest(){
        String sObjectApiName=EM006_Reception.SOBJECT_API_NAME;
        System.runAs(testUser) {
            //test getNotifactionActionTest as an administrator user 
            Test.startTest();
            String query = EM006_Reception.getNotifactionAction(sObjectApiName);
            Test.stopTest();
            //expecting list of one reception with the same order form Id 
            System.assertEquals( query != '', true );
    }
    }
     @IsTest
    public static void  getTotalAmountTTCTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Decimal amountTTC = EM006_Reception.getTotalAmountTTC( rec.Id );
            Test.stopTest();
            //expecting list of one reception with the same order form Id 
            System.assertEquals(amountTTC >= 0 , true );
    }
    
    }
}