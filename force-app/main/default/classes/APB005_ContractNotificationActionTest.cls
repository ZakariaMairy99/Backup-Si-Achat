/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  APB005_ContractNotificationAction test class
*/
@IsTest
public class APB005_ContractNotificationActionTest {
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @isTest
    public static void ContractNotificationActionTest(){   
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //code tva 
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            //insert contract
            Contract__c Contrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                         RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID ,
                                                                                         NotifyAmountEquOrInfToPerc__c = 10.5
                                                                                        ), 
                                                                         'TestFactoryDefaults.ContratDefaults',true);  
            Test.startTest();
            APB005_ContractNotificationAction crcb = new APB005_ContractNotificationAction();
            Id batchId = Database.executeBatch(crcb,200);
            Test.stopTest();
            List<Contract__c> contracts = Database.query(EM008_Contract.getNotifactionAction('Contract__c'));
            System.assertEquals(contracts.size() , 0);
            
        }
    }
}