/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class EM014_ApprovalMatrixParameterTest {
    static User testUser;
    static{
    	//Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }
    
    @isTest
    public static void getMapByUserIdTest(){
        System.runAs(testUser) { 
            TestFactory.createSObjectList(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=testUser.Id),2, 
                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            Set<Id> userdIds = new Set<Id>();
            userdIds.add(testUser.Id);
            Map<Id, list<ApprovalMatrixParameter__c>> app = EM014_ApprovalMatrixParameter.getMapByUserId(userdIds);
            System.assertEquals(app.size(), 1);
        }
    }
     
    @isTest
    public static void getMapByDelegatedUserIdTest(){
        System.runAs(testUser) { 
	    	TestFactory.createSObjectList(new ApprovalMatrixParameter__c(Country__c = 'MA',DelegatedUser__c=testUser.Id),2, 
                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            Set<Id> userdIds = new Set<Id>();
            userdIds.add(testUser.Id);
            Map<Id, list<ApprovalMatrixParameter__c>> app = EM014_ApprovalMatrixParameter.getMapByDelegatedUserId(userdIds);
            System.assertEquals(app.size(), 1);
        }
    }

    
    @isTest
    public static void getMatrixGroupByObjectTest(){
           System.runAs(testUser) {
            TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=testUser.Id), 
                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
	    	//test getMatrixGroupByObjectTest as an administrator user 
            AggregateResult[] agRes = EM014_ApprovalMatrixParameter.getMatrixGroupByObject();
            System.assertEquals(agRes.size(), 1);
    	}
    }

    
    @isTest
    public static void getListByObjectAndCountryAndRecordTypeTest(){
        System.runAs(testUser) { 
	    	TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA',RecordTypeDevelopperName__c='ForeignSupplier'), 
                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            List<ApprovalMatrixParameter__c> app = EM014_ApprovalMatrixParameter.getListByObjectAndCountryAndRecordType('Account','MA','ForeignSupplier');
            System.assertEquals(app.size(), 1);
        }       
    }

    
    @isTest
    public static void getListByObjectAndCountryTest(){
        System.runAs(testUser) { 
	    	TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA'), 
                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            List<ApprovalMatrixParameter__c> app = EM014_ApprovalMatrixParameter.getListByObjectAndCountry('Account','MA');
            System.assertEquals(app.size(), 1);
        }       
    }
}