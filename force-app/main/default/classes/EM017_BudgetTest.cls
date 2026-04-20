/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description : EM017_Budget  test class
*/ 
@isTest
public class EM017_BudgetTest {

   	static User testUser;
    static Entity__c ent;
    static CostCenter__c cc ;
    static PurchaseFamilyCode__c pfc;
    static Budget__c budget ;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
        
        ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
        
        cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
        
       	pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
        
    	budget = (Budget__c)TestFactory.createSObject(new Budget__c(CostCenter__c = cc.Id , PurchaseFamilyCode__c = pfc.Id , Entity__c = ent.Id , BudgetAmount__c = 100000000), 'TestFactoryDefaults.BudgetDefaults',true);
        }
    }

    	 @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        System.runAs(testUser) {

            Test.startTest();
        	List<Budget__c> budgetList = EM017_Budget.getListByIds(new Set<ID>{budget.Id});
            Test.stopTest();

            System.assertEquals(budgetList.size(), 1); 
         }
    }


}