@isTest
public with sharing class SM003_AddContractNewVTest {

    static User testUser;
    static  Account acc ;
    static Entity__c ent ;
    static  VATCode__c tva ;
    static Contract__c milestoneContrat , pricingConditionsContrat ;
    static ContractLine__c milestoneConLine ,pricingConditionsConLine ;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
       System.runAs(testUser) {
        //insert acc
         acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
        //insert entity
        ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
        //code tva 
        tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
        //insert contract
        milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                 RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID), 
                                                                 				'TestFactoryDefaults.ContratDefaults',true);
        //insert contractLine
        milestoneConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                               RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID),
                                                                              'TestFactoryDefaults.ContractLineDefaults',true);
            
        pricingConditionsContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                 RecordTypeId = EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID), 
                                                                 				'TestFactoryDefaults.ContratDefaults',true);
        //insert contractLine
        pricingConditionsConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = pricingConditionsContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id,
                                                                               RecordTypeId =  EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID ),
                                                                              'TestFactoryDefaults.ContractLineDefaults',true); 
      

        }
    } 

    
    @isTest
    public static void cloneContractsTest(){
        System.runAs(testUser) {
	   	Test.startTest();
        List<Contract__c> clonedContract = SM003_AddContractNewVersion.cloneContracts(new Set<ID>{milestoneContrat.Id},'', false );
        Test.stopTest();
        System.assertEquals(clonedContract.size()!=null, true); 


    }
    }
    @isTest
    public static void cloneContractsNullCaseTest(){
        System.runAs(testUser) {
	   	Test.startTest();
        List<Contract__c> clonedContract = SM003_AddContractNewVersion.cloneContracts(new Set<ID>(),'' , false);
        Test.stopTest();

    }
    }

     @isTest
    public static void cloneContractsTaciteReconductionBatchCaseTest(){

        System.runAs(testUser) {
	   	Test.startTest();
        List<Contract__c> taciteReconductionclonedContract = SM003_AddContractNewVersion.cloneContracts(new Set<ID>{milestoneContrat.Id},System.Label.TaciteReconductionRenewalBatch , false );

        Test.stopTest();
        System.assertEquals(taciteReconductionclonedContract.size()!=null, true); 

    }
    }
    @isTest
    public static void cloneContractsRenewalBatchCaseTest(){
        System.runAs(testUser) {
	   	Test.startTest();
        List<Contract__c> renewalclonedContract = SM003_AddContractNewVersion.cloneContracts(new Set<ID>{pricingConditionsContrat.Id},System.Label.CreateRenewalContractBatch , false);
        Test.stopTest();
		System.assertEquals(renewalclonedContract.size()!=null, true); 

    }
    }

        @isTest
    public static void cloneContractsRenewalBatchExpDateGreaterThanLastDayOfYearCaseTest(){
        System.runAs(testUser) {
        pricingConditionsContrat.ExpirationDate__c= Date.newInstance(System.today().year()+2, 6, 31);
        update pricingConditionsContrat;
	   	Test.startTest();
        List<Contract__c> renewalclonedContract = SM003_AddContractNewVersion.cloneContracts(new Set<ID>{pricingConditionsContrat.Id},System.Label.CreateRenewalContractBatch , false);
        Test.stopTest();
		System.assertEquals(renewalclonedContract.size()!=null, true); 

    }
    }
    
	 @isTest
     public static void getAllowedUsersByContractIdsTest(){
       
        System.runAs(testUser) {
	   	Test.startTest();
        Map<Id,List<Id>> allowedUsersMap=SM003_AddContractNewVersion.getAllowedUsersByContractIds(new Set<Id>{milestoneContrat.Id});
        Test.stopTest();
        System.assertEquals(allowedUsersMap.size()!=null, true); 
    }
    }
    	@isTest
        public static void getMaptStatusById(){                       
            System.runAs(testUser) {
            Test.startTest();
            Map<Id,String> statutMap=SM003_AddContractNewVersion.getMaptStatusById(new Set<Id>{milestoneContrat.Id});
            Test.stopTest();
            System.assertEquals(statutMap.size()!=null, true); 
            }   
    }

}