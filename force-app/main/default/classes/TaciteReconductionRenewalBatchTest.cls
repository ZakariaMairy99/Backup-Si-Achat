/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description TaciteReconductionRenewalBatch test class
*/
@isTest
public class TaciteReconductionRenewalBatchTest {

    static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

     @isTest
    public static void taciteReconductionbatchTest(){   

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
                                                                                 ExpirationDate__c= System.today()), 
                                                                				'TestFactoryDefaults.ContratDefaults',true);      
            milestoneContrat.Status__c=EM008_Contract.APPROAVAL_STATUS_APPROVED;
            ObjectUtils.updateByPassingValidation(milestoneContrat);
             System.debug(' contrat  '+milestoneContrat);
            Test.startTest();
            TaciteReconductionRenewalBatch crcb = new TaciteReconductionRenewalBatch();
            Id batchId = Database.executeBatch(crcb,200);
            Test.stopTest();
            List<Contract__c> createdContrat = [SELECT Id   FROM Contract__c where ContractVersion__c =: milestoneContrat.Id];
            System.assertEquals(createdContrat.size()>0, true);
       }
    }
}