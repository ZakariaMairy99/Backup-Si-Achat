/**
* @author D&A TECHNOLOGIES
* @date Création 
* @updated 
* @description EM037_TechnicalPayment Test  class
*/
@isTest
public with sharing class EM037_TechnicalPaymentTest {
    static User testUser;
    static TechnicalPayment__c techPaimnt;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            //insert Invoice
            Account acc = (Account)TestFactory.createSObject(new Account(RecordTypeId = EM001_Account.RT_PassengerSupplier), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //techPaiement
            techPaimnt =  new TechnicalPayment__c(RecordTypeId=EM037_TechnicalPayment.RT_RefundsPPR,Entity__c=ent.Id,Supplier__c=acc.Id,
                                                    Status__c = EM037_TechnicalPayment.STATUS_EN_COURS_CREATION );
            insert techPaimnt;
        }
    }

    @IsTest
    public static void  getListByIdsByFilterTest() {
        //set up test data
        String filter = 'Id = \''+techPaimnt.Id+'\'';
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<TechnicalPayment__c> techList = EM037_TechnicalPayment.getListByFilters(filter);
            Test.stopTest();
            //expecting list of one techPaimnt 
            System.assertEquals(techList.size(), 1); 
        }
    }
}