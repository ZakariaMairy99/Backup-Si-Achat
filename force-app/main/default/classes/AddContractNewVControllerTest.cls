/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description  - Classe de test Ajouter une nouvelle version du contrat Controller
*/
@isTest
public with sharing class AddContractNewVControllerTest {
    
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

    
    @isTest
    public static void cloneContractTest(){
        //	Id pricingConditionConId = [SELECT Id  , RecordTypeId FROM Contract__c  LIMIT 2 OFFSET 1].Id;
        
        System.runAs(testUser) {
            
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c pricingConditionsContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                                          RecordTypeId = EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID), 
                                                                                          'TestFactoryDefaults.ContratDefaults',true);
            Test.startTest();
            Id clonedContractId = AddContractNewVController.cloneContract(pricingConditionsContrat.Id,false);
            Test.stopTest();
            System.assertEquals(clonedContractId!=null, true); 
            
        }
    }
    
    @isTest
    public static void cloneContractNullCaseTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            Id clonedContractId = AddContractNewVController.cloneContract(null,false);
            Test.stopTest();
            System.assertEquals(clonedContractId == null, true); 
            
        }
    }
    
    @isTest
    public static void getAllowedUsersByContractIdsTest(){       
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c pricingConditionsContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                                          RecordTypeId = EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID), 
                                                                                          'TestFactoryDefaults.ContratDefaults',true);
            Test.startTest();
            List<Id> usersList=AddContractNewVController.getAllowedUsersByContractIds(pricingConditionsContrat.Id);
            Test.stopTest();
            System.assertEquals(usersList.size()>0, true); 
        }
    }
    @isTest
    public static void getAllowedUsersByContractIdsNullCaseTest(){       
        System.runAs(testUser) {
            Test.startTest();
            List<Id> usersList=AddContractNewVController.getAllowedUsersByContractIds(null);
            Test.stopTest();
            System.assertEquals(usersList == null , true); 
        }
    }
    @isTest
    public static void getMaptStatusByIdTest(){                       
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c pricingConditionsContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                                          RecordTypeId = EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID), 
                                                                                          'TestFactoryDefaults.ContratDefaults',true);
            Test.startTest();
            String statut=AddContractNewVController.getMaptStatusById(pricingConditionsContrat.Id);
            Test.stopTest();
            System.assertEquals(statut!=null, true); 
        }   
    }
    @isTest
    public static void getMaptStatusByIdNullCaseTest(){                       
        System.runAs(testUser) {
            Test.startTest();
            String statut=AddContractNewVController.getMaptStatusById(null);
            Test.stopTest();
            System.assertEquals(statut == null, true); 
            
        }   
    }
    
    
}