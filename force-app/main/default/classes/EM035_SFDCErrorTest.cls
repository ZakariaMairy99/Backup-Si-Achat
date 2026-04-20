/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description EM035_SFDCError test class
*/
@isTest
public with sharing class EM035_SFDCErrorTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    @testSetup static void setup() {
        System.runAs(testUser) {
            SFDCError__c err = new SFDCError__c(Status__c = EM035_SFDCError.STATUS_OPEN,RecordId__c = testUser.Id,ClassName__c = 'EM035_SFDCErrorTest',
                                                Action__c = 'test',ActionDate__c = datetime.now(),ErrorMessage__c = 'error test');
            insert err;
        }
    }

    @IsTest
    public static void  getAllTest() {
        System.runAs(testUser) {
            Test.startTest();
                List<SFDCError__c> sfdcErr = EM035_SFDCError.getAll();
            Test.stopTest();
            System.assertEquals(sfdcErr.size(), 1); 
        }
    }
}