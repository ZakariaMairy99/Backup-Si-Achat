@isTest
public with sharing class CreateRenContractBatTest {
    
    static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    @testSetup 
    static void setup() {
          System.runAs(testUser) {
        //insert acc
         Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
        //insert entity
        Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
        //code tva 
        VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
        //insert contract
        Contract__c milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                 RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID ,
                                                                                 ExpirationDate__c= Date.newInstance(System.today().year()+1, 1, 31)), 
                                                                				'TestFactoryDefaults.ContratDefaults',true);        
          }
    }
    @isTest
    public static void ContractRenewalbatchTest(){   
        Id contratId = [SELECT Id  , Status__c FROM Contract__c  LIMIT 1].Id;
        Contract__c contrat = [SELECT Id  , Status__c , ExpirationDate__c , ContractStartDate__c , ContractStatus__c FROM Contract__c  LIMIT 1];
		System.debug(' useeer '+UserInfo.getFirstName());
        System.runAs(testUser) {
        contrat.Status__c=EM008_Contract.APPROAVAL_STATUS_APPROVED;
            ObjectUtils.updateByPassingValidation(new List<Contract__c>{contrat});
         System.debug(' contrat  '+contrat);


        Test.startTest();
        CreateRenewalContractBatch crcb = new CreateRenewalContractBatch();
        Id batchId = Database.executeBatch(crcb,200);
        Test.stopTest();
        List<Contract__c> createdContrat = [SELECT Id   FROM Contract__c where ContractVersion__c =: contratId];
        System.assertEquals(createdContrat.size()>0, true);
       }
    }
}