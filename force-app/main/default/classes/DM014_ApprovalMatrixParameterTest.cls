/**
 * @author D&A TECHNOLOGIES
 * @date Création 

 * @description
 */
@isTest
public class DM014_ApprovalMatrixParameterTest {
    static User testUser;
    static{
    	//Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }
    
    @isTest
    public static void getListByUserIdsTest(){
        System.runAs(testUser) { 
            TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=testUser.Id), 
                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            Set<Id> userdIds = new Set<Id>();
            userdIds.add(testUser.Id);
            List<ApprovalMatrixParameter__c> app = DM014_ApprovalMatrixParameter.getListByUserIds(userdIds);
            System.assertEquals(app.size(), 1);
        }
    }
    
    @isTest
    public static void getListByDelegatedUserIdsTest(){
        System.runAs(testUser) { 
	    	TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',DelegatedUser__c=testUser.Id), 
                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            Set<Id> userdIds = new Set<Id>();
            userdIds.add(testUser.Id);
            List<ApprovalMatrixParameter__c> app = DM014_ApprovalMatrixParameter.getListByDelegatedUserIds(userdIds);
            System.assertEquals(app.size(), 1);
        }
    }
    
    @isTest
    public static void getMatrixGroupByObjectTest(){
           System.runAs(testUser) {
            TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=testUser.Id), 
                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
	    	//test getMatrixGroupByObjectTest as an administrator user 
            AggregateResult[] agRes = DM014_ApprovalMatrixParameter.getMatrixGroupByObject();
            System.assertEquals(agRes.size(), 1);
    	}
    }

    @isTest
    public static void getAllByFilterTest(){
        System.runAs(testUser) { 
	    	TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',DelegatedUser__c=testUser.Id), 
                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            String filter = 'DelegatedUser__c=\''+testUser.Id+'\'';
            List<ApprovalMatrixParameter__c> app = DM014_ApprovalMatrixParameter.getAllByFilter(filter);
            System.assertEquals(app.size(), 1);
        }       
    }      

}