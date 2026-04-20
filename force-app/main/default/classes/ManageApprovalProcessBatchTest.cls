/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification 
 * @description
 */
@isTest
public with sharing class ManageApprovalProcessBatchTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    @isTest public static void batchTest(){
        System.runAs(testUser) {
            TestFactory.createSObject(new Absence__c(User__c=UserInfo.getUserId(),StartDate__c = System.today()), 'TestFactoryDefaults.AbsenceDefaults',true);      
            Test.startTest();
                ManageApprovalProcessBatch crn= new ManageApprovalProcessBatch();
                Id jobId = Database.executeBatch(crn,200);
                List<SFDCError__c> errors = EM035_SFDCError.getAll();
                System.assertEquals(errors.size(), 0);
            Test.stopTest();
        }  
    }
}