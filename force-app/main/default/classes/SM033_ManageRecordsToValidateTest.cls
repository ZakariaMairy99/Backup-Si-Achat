/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  SM033_ManageRecordsToValidate test class
*/
@isTest
public class SM033_ManageRecordsToValidateTest {
    
      static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());

        insert testUser;
    } 
     @IsTest
    public static void  getRecordsTest() {
        System.runAs(testUser){
        Account acc = (Account)TestFactory.createSObject(new Account(Status__c = EM001_Account.STATUS_BEING_CREATED), 'TestFactoryDefaults.AccountDefaults',true);
        acc.TECH_ApprovalsID__c = testUser.Id;
        acc.Status__c = EM001_Account.STATUS_BEING_VALIDATED;
        ObjectUtils.updateByPassingValidation(acc);
        Test.startTest();
           List<sObject> sobjs= SM033_ManageRecordsToValidate.getRecords();
        Test.stopTest();


        }
        }

}