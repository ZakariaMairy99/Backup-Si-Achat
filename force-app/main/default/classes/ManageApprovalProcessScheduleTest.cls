/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class ManageApprovalProcessScheduleTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    @isTest
    public static void executeBatchSchedulerTest(){  
        System.runAs(testUser){
            Test.StartTest();
                ManageApprovalProcessSchedule testsche = new ManageApprovalProcessSchedule();
                String sch = '0 0 2 * * ?';
                system.schedule('Test status Check', sch, testsche );
            Test.stopTest();
        }
    }
}