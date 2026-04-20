/** 
* @author Team Test
* @date Création 
* @description : Test class for theService Update CloseDate field in Account 
*/ 

@isTest
public with sharing class SM013_UpdateCloseDateTest {
    static User testUser;
    static  Account acc;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            acc = (Account)TestFactory.createSObject(new Account(Status__c=EM001_Account.STATUS_BEING_CREATED),'TestFactoryDefaults.AccountDefaults',true);
        }
    }
    
    @IsTest
    public static void  updateCloseDateTest() 
    { 
        //set up test data
        System.runAs(testUser) {
            acc.Status__c=EM001_Account.STATUS_BLACKLISTE;
            ObjectUtils.updateByPassingValidation(acc);
            //test updateCloseDate as an administrator user 
            Test.startTest();
            SM013_UpdateCloseDate.updateCloseDate(new List<Account>{acc}, new map<Id, Account>{acc.Id => acc});
            Test.stopTest();
            System.assertEquals(EM001_Account.getListByIds(new Set<Id> {acc.Id})[0].CloseDate__c  ,System.today());
        }
    }
}