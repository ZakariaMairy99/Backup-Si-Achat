//D&A TECHNOLOGIES
//in progress
@isTest
public class DM009_ContractLineTest {
    
    static User testUser;
    static Account acc ;
    static Entity__c ent ;
    static CostCenter__c cc ;
    static PurchaseFamilyCode__c pfc ;
    static VATCode__c tva , defaultTvaCode ;
    static Contract__c milestoneContrat , pricingConditionsContrat ;
    static AssetCode__c asset;
    static ContractLine__c milestoneConLine , milestoneConLine2 , pricingConditionsConLine ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            defaultTvaCode = (VATCode__c)TestFactory.createSObject(new VATCode__c( Name = 'V0 - (EXONERATION DE TVA  0%)',VATCodeNumber__c = 'V0',
                                                                                  VAT__c = 0 ,  Entity__c = ent.Id),
                                                                   'TestFactoryDefaults.VATCodeDefaults',true);
            
            asset=(AssetCode__c)TestFactory.createSObject(new AssetCode__c( Name ='Test' , statut__c = EM030_AssetCode.STATUS_EN_COURS , CostCenter__c =cc.Id , Entity__c = ent.Id ), 'TestFactoryDefaults.AssetCodeDefaults', true);
            
            
            milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                      RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID , WithRas__c =true , RASAmount__c = 100 ), 
                                                                      'TestFactoryDefaults.ContratDefaults',true);
            //insert contractLine
            milestoneConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                               RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID, PurchaseFamilyCode__c = pfc.Id ,CostCenter__c = cc.Id ),
                                                                           'TestFactoryDefaults.ContractLineDefaults',true);
            milestoneConLine2 =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id ,CostCenter__c = cc.Id),
                                                                            'TestFactoryDefaults.ContractLineDefaults',true);
            
            pricingConditionsContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                              RecordTypeId = EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID), 
                                                                              'TestFactoryDefaults.ContratDefaults',true);
            //insert contractLine
            pricingConditionsConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = pricingConditionsContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id, HTAmount__c=2000,
                                                                                                       RecordTypeId =  EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID ),
                                                                                   'TestFactoryDefaults.ContractLineDefaults',true);      
        } 
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> conLineList = DM009_ContractLine.getListByIds(new Set<ID>{milestoneConLine.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(conLineList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getContractPricingConditionsLinesTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> conLineList = DM009_ContractLine.getContractPricingConditionsLines(new Set<ID>{pricingConditionsContrat.Id});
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
            List<ContractLine__c> conLineList = DM009_ContractLine.getListByContractIds(new Set<ID>{milestoneContrat.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(conLineList.size(), 2); 
        }
    }

    @IsTest
    public static void  UpdateCLMontantTVATest() {
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            DM009_ContractLine.UpdateCLMontantTVA(new Set<ID>{pricingConditionsConLine.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            List <ContractLine__c> updatedCl = EM009_ContractLine.getListByIds(new Set<Id> {pricingConditionsConLine.Id}); 
            System.assertEquals(updatedCl[0].TVAAmount__c , 200 ); 
        }
    }

    @IsTest
    public static void  UpdateCLHTAmountTest() {
        
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            DM009_ContractLine.UpdateCLHTAmount(new List<ContractLine__c>{milestoneConLine});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(milestoneConLine2.HTAmount__c == 1000 , true); 
        }
    }

    @IsTest
    public static void  countAllMilestonesOfContractByContractIdTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Integer count= DM009_ContractLine.countAllMilestonesOfContractByContractId( new Set<Id>{milestoneContrat.Id});
            Test.stopTest();
            System.assertEquals(count , 2); 
        }
    }

    @IsTest
    public static void  countAllMilestonesOfContractByContractIdNullCaseTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Integer count= DM009_ContractLine.countAllMilestonesOfContractByContractId(new Set<Id>{null});
            Test.stopTest();
            System.assertEquals(count , 0); 
        }
    }
    
    @IsTest
    public static void  GetMileStonesByContractIdTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> contractList =DM009_ContractLine.GetMileStonesByContractId( new Set<Id>{milestoneContrat.Id});
            Test.stopTest();
            System.assertEquals(contractList.size() , 2); 
        }
    }

    @IsTest
    public static void  GetMileStonesByContractIdNullCaseTest() {
        
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> contractList =DM009_ContractLine.GetMileStonesByContractId( new Set<Id>{null});
            Test.stopTest();
            System.assertEquals(contractList == null , true); 
        }
    }

    @IsTest
    public static void  deleteGeneratedMilestonesTest() {
        
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            DM009_ContractLine.deleteGeneratedMilestones( new Set<Id>{milestoneConLine.Id});
            Test.stopTest();
        }
    }

    @IsTest
    public static void deleteExistingMilestonesTest() {
        
        System.debug('deleteExistingMilestonesTest '+milestoneConLine.Id);	
        System.runAs(testUser) {
            SM016_ManageMileStones.CreateMileStoneVersion(new Set<Id>{milestoneConLine.Id}, System.today().AddYears(1));
            Test.startTest();
            DM009_ContractLine.deleteExistingMilestones(milestoneConLine.Id);
            Test.stopTest();
        }
    }

    @IsTest
    public static void getCreateInvoicesTwoDaysBeforeMilestonesDateBatchQueryTest() {
        System.runAs(testUser) {
            Test.startTest();
            String query = DM009_ContractLine.getCreateInvoicesBeforeMilestonesDateBatchQuery();
            Test.stopTest();
            System.assertEquals(query != null , true); 
            
        }
    }
    
    @IsTest
    public static void getListByAssetCodeIdsTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<ContractLine__c> contractLine =DM009_ContractLine.getListByAssetCodeIds(new Set<Id>{Asset.Id} );
            System.assertEquals(contractLine.size() , 0); 
            
        }
    }   
}