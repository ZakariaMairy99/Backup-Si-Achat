//D&A TECHNOLOGIES
//in progress
@isTest
public class DM017_BudgetTest {
    
    static User testUser;
    static Budget__c budget ;
    static  PurchaseFamilyCode__c pfc ;
    static CostCenter__c cc ;
    static Entity__c ent ; 
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
           
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            budget = (Budget__c)TestFactory.createSObject(new Budget__c(BudgetAmount__c=5000,CostCenter__c = cc.Id , PurchaseFamilyCode__c = pfc.Id , Entity__c = ent.Id), 'TestFactoryDefaults.BudgetDefaults',true);

        }
    
}

    
    
    @isTest
    public static void getListByIdsTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<Budget__c> budgetList = DM017_Budget.getListByIds(new Set<ID>{budget.Id});
            Test.stopTest();
            System.assertEquals(budgetList.size(), 1); 
        }
        
    }
    
}