//D&A TECHNOLOGIES
//in progress
@isTest
public class EM009_ContractLineTest {
    
    static User testUser;
    static ContractLine__c pricingConditionsConLine;
    static Contract__c pricingConditionsContrat;
    static  Contract__c milestoneContrat;
    static VATCode__c tva;
    static AssetCode__c assetCode;
    static Entity__c ent;
    static Account acc;
    static ContractLine__c milestoneConLine;
    static ContractLine__c milestoneConLine2;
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
            //Asset code
            assetCode= (AssetCode__c)TestFactory.createSObject(new AssetCode__c(),'TestFactoryDefaults.AssetCodeDefaults',true);
            //insert contract
            milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                      RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID), 
                                                                      'TestFactoryDefaults.ContratDefaults',true);
            //insert contractLine
            milestoneConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                               RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID),
                                                                           'TestFactoryDefaults.ContractLineDefaults',true);
            milestoneConLine2 =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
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
    @IsTest
    public static void  getMapOfContractLineByIdsTest() {
        //set up test data
        System.runAs(testUser) { 
            Test.startTest();
            Map<Id,List<ContractLine__c>> conLineList = EM009_ContractLine.getMapOfContractLineByIds(new Set<ID>{milestoneContrat.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(conLineList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListPricingConditionsLinesByContractIdsTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> conLineList = EM009_ContractLine.getListPricingConditionsLinesByContractIds(new Set<ID>{pricingConditionsContrat.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(conLineList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> conLineList = EM009_ContractLine.getListByIds(new Set<ID>{milestoneConLine.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(conLineList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByContractIdsTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> conLineList = EM009_ContractLine.getListByContractIds(new Set<ID>{milestoneContrat.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(conLineList.size(), 2); 
        }
    }
    
    
    @IsTest
    public static void  UpdateCLMontantTVATest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            EM009_ContractLine.UpdateCLMontantTVA(new Set<ID>{milestoneContrat.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(milestoneConLine.TVAAmount__c != 0 , true); 
        }
    }
    
    @IsTest
    public static void  getContractPricingConditionsLinesByContractIdTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Map<Id,List<ContractLine__c>> clMap=EM009_ContractLine.getContractPricingConditionsLinesByContractId(new Set<ID>{pricingConditionsContrat.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(clMap.size() , 1); 
        }
    }
     @IsTest
    public static void  getContractPricingConditionsLinesByContractIdTest2() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Map<Id,List<ContractLine__c>> clMap=EM009_ContractLine.getContractPricingConditionsLinesByContractId(new Set<ID>{pricingConditionsContrat.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(clMap.size() , 1); 
        }
    }
    @IsTest
    public static void  UpdateCLHTAmountTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            EM009_ContractLine.UpdateCLHTAmount(new List<ContractLine__c>{milestoneConLine});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(milestoneConLine.HTAmount__c == 1000 , true); 
        }
    }
    @IsTest
    public static void  GetMileStonesByContractIdTest() {
        //set up test data 
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> contractList =EM009_ContractLine.GetMileStonesByContractId( new Set<Id>{milestoneContrat.Id});
            Test.stopTest();
            System.assertEquals(contractList.size() , 2); 
        }
    }
    @IsTest
    public static void  deleteGeneratedMilestonesTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            EM009_ContractLine.deleteGeneratedMilestones( new Set<Id>{milestoneConLine2.Id});
            Test.stopTest();
        }
    }
    @IsTest
    public static void deleteExistingMilestonesTest() {
        //set up test data 		
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            EM009_ContractLine.deleteExistingMilestones(milestoneConLine2.Id);
            Test.stopTest();
        }
    }
    @IsTest
    public static void  getCreateInvoicesTwoDaysBeforeMilestonesDateBatchQueryTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            String query = EM009_ContractLine.getCreateInvoicesBeforeMilestonesDateBatchQuery();
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(query!='', true); 
        }
    }
    @IsTest
    public static void countAllMilestonesOfContractByContractIdTest () {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Integer count= EM009_ContractLine.countAllMilestonesOfContractByContractId( new Set<Id>{milestoneContrat.Id});
            Test.stopTest();
            System.assertEquals(count , 2); 
        }
    }
    @IsTest
    public static void getListAvanceLinesByContractIdsTest () {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> clList= EM009_ContractLine.getListAvanceLinesByContractIds(new Set<Id>{milestoneContrat.Id});
            Test.stopTest();
            System.assertEquals(clList != null , true ); 
        }
    }
    @IsTest
    public static void getListByAssetCodeIdsTest(){
       System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> clList= EM009_ContractLine.getListByAssetCodeIds(new Set<Id>{assetCode.Id});
            Test.stopTest();
            System.assertEquals(clList.size()==0 , true ); 
        } 
        
    }
    
}