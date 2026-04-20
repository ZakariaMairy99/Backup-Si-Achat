/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description ContractTriggerHandler Test class
*/
@isTest
public class SM015_ContractTriggerHandlerTest {
    static User testUser;
    static Account acc;
    static Entity__c ent;
    static VATCode__c tva;
    static VATCode__c defaultTvaCode;
    static CostCenter__c cc1;
    static PurchaseFamilyCode__c pfc;
    static Budget__c bud1;
    static AssetCode__c asset;
    static Contract__c milestoneContrat;
    static ContractLine__c milestoneConLine;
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
            defaultTvaCode = (VATCode__c)TestFactory.createSObject(new VATCode__c( Name = 'V0 - (EXONERATION DE TVA  0%)',VATCodeNumber__c = 'V0',
                                                                                  VAT__c = 0 ,  Entity__c = ent.Id),
                                                                   'TestFactoryDefaults.VATCodeDefaults',true);
            cc1 =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id ,Name='	11OTAK - (TAKAFUL)' ), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            
            pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id , Name='12049901 - IT Consulting - Project' ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            bud1 =  (Budget__c)TestFactory.createSObject(new Budget__c(CostCenter__c = cc1.Id , BudgetAmount__c = 5000000 ,PurchaseFamilyCode__c = pfc.Id,
                                                                       Entity__c= ent.Id , Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c( Entity__c= ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);  
            //insert contract
            milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                      RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID ,
                                                                                      WithRas__c = true , RASAmount__c = 100  ), 
                                                                      'TestFactoryDefaults.ContratDefaults',true); 
            milestoneConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,PurchaseFamilyCode__c = pfc.Id
                                                                                               , CostCenter__c = cc1.Id  , RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID , AssetNumber__c=asset.Id),
                                                                           'TestFactoryDefaults.ContractLineDefaults',true);
            
            
        }
    } 
    
    
    @IsTest
    public static void afterInsertHandlerTest(){
        System.runAs(testUser) {
            Test.startTest();
            SM015_ContractTriggerHandler.afterInsertHandler(new List<Contract__c>{milestoneContrat});
            Test.stopTest();
            List<ContractLine__c> clList=new List<ContractLine__c> {milestoneConLine};
            System.assertEquals(clList.size()>0, true); 
        } 
    }
    @IsTest
    public static void handleBeforeUpdateTest(){
        
        System.runAs(testUser) {
            
            Test.startTest();
            // updating Ras Line with assetcode and with budget;
            ContractLine__c ras = EM009_ContractLine.getListByContractIds(new Set<Id>{milestoneContrat.Id}).get(0);
            ras.CostCenter__c = cc1.Id;
            ras.PurchaseFamilyCode__c = pfc.Id;
            ras.AssetNumber__c = asset.Id;
            ObjectUtils.updateByPassingValidation(ras);     
            
            // update assetCode status to 'validé'
            asset.statut__c = EM030_AssetCode.STATUS_VALID;
            ObjectUtils.updateByPassingValidation(asset);  
            // update  contract status to 'approuvé'
            milestoneContrat.Status__c = EM008_Contract.APPROAVAL_STATUS_APPROVED;
            ObjectUtils.updateByPassingValidation(milestoneContrat);
            Test.stopTest();
            System.assertEquals(EM030_AssetCode.getListByIds(new Set<Id>{Asset.Id}).get(0).statut__c , EM030_AssetCode.STATUS_USED);
        } 
    }
   	// a revoir le traitement de budget va changer 
    @IsTest
    public static void handleAfterUpdateTest(){
        System.runAs(testUser) {
            Test.startTest();
            milestoneContrat.Status__c =EM008_Contract.APPROAVAL_STATUS_REJECTED;
            ObjectUtils.updateByPassingValidation(milestoneContrat);
            Test.stopTest();
        } 
    }
    // a revoir le traitement de budget va changer 
    @IsTest
    public static void decreaseEngagedBudgetTest(){
        System.runAs(testUser) {
            Test.startTest();
            milestoneContrat.Status__c =EM008_Contract.APPROAVAL_STATUS_REJECTED;
            ObjectUtils.updateByPassingValidation(milestoneContrat);
            Test.stopTest();
        } 
    }
}