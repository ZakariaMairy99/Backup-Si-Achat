/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  classe de test pour le controlleur  : LwcLightningDataTableController
*/
@isTest
public with sharing class LwcLightningDataTableControllerTest {

    static User testUser;
	static Account acc ;
    static Entity__c ent ;
    static Contract__c contrat;
    static Invoice__c facture ;
    static{
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
         System.runAs(testUser) {
         acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
         ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
         contrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id), 'TestFactoryDefaults.ContratDefaults',true);
         facture =  (Invoice__c)TestFactory.createSObject(new Invoice__c(RecordTypeId =EM012_Invoice.RT_ContractBaseInvoice ,Contract__c=contrat.Id , PaymentMethod__c ='B'), 'TestFactoryDefaults.InvoiceDefaults',true);
         }
    } 



        @IsTest
        public static void getRecordsTest(){
        system.debug('>>> TEST METHOD getRecordsTest<<<');
        System.runAs(testUser){
            Test.startTest();
            Id conId = [SELECT Id FROM Contract__c LIMIT 1].Id;
            Id version=AddContractNewVController.cloneContract(contrat.Id,false);
            List<Contract__c> Contracts=LwcLightningDataTableController.getRecords(contrat.Id,EM008_Contract.SOBJECT_API_NAME);
            System.assertEquals(Contracts.size()>0, true);
            List<Invoice__c> factures=LwcLightningDataTableController.getRecords(contrat.Id,EM012_Invoice.SOBJECT_API_NAME);
            System.assertEquals(factures.size()>0, true);
            Test.stopTest(); 
        }
    }

        @IsTest
        public static void countRecordsTest(){
        system.debug('>>> TEST METHOD countRecordsTest<<<');
        System.runAs(testUser){
            Test.startTest();
            Id version=AddContractNewVController.cloneContract(contrat.Id,false);
            Integer contractNumber=LwcLightningDataTableController.countRecords(contrat.Id, EM008_Contract.SOBJECT_API_NAME);
            System.assertEquals(2, contractNumber);
            Integer invoiceNumber=LwcLightningDataTableController.countRecords(contrat.Id , EM012_Invoice.SOBJECT_API_NAME);
            System.assertEquals(1, invoiceNumber);
            Test.stopTest(); 
        }
    }
        @IsTest
        public static void getFieldSetTest(){

        System.runAs(testUser){
            Test.startTest();
            String expectedContractFieldSet=LwcLightningDataTableController.getFieldSet(EM008_Contract.SOBJECT_API_NAME , EM008_Contract.FIELDSET_NAME);

            System.assertEquals(expectedContractFieldSet!=null, true);
            Test.stopTest(); 
        }
    }
         @IsTest
        public static void getFieldSetExceptionCaseTest(){
        System.runAs(testUser){
            Test.startTest();
            String expectedContractFieldSet=LwcLightningDataTableController.getFieldSet('' , '');
            System.assertEquals(expectedContractFieldSet!=null, true);
            Test.stopTest(); 
        }
    }
}