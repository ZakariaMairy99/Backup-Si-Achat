/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description ApprovalProcessActionsController test class
* A revoir car le calcule de budget va se changer 
*/
@isTest
public class SM009_ContractLineTriggerHandlerTest {
    static User testUser;
    static VATCode__c tva;
    static AssetCode__c assetCode;
    static Entity__c ent;
    static Account acc;
    static Contract__c con;
    static ContractLine__c conLine;
    static PurchaseFamilyCode__c pfc ;
    static CostCenter__c cc ;
    static Budget__c bud1  ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {           
            acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                         RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                         BillingDate__c =System.today().addDays(-6)), 
                                                         'TestFactoryDefaults.ContratDefaults',true); 
            
            assetCode = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);
            
            conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true , AssetNumber__c = assetCode.Id),
                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            bud1 =  (Budget__c)TestFactory.createSObject(new Budget__c(PurchaseFamilyCode__c = pfc.Id , CostCenter__c = cc.Id , BudgetAmount__c = 5000000 ,
                                                                       Entity__c= ent.Id , Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            
            
        }
    } 
    @IsTest
    public static void  handleBeforeInsertTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            conLine.CompleteDescription__c = 'Test' ;
            
            assetCode.immoCode__c ='012345678901';
            ObjectUtils.updateByPassingValidation(assetCode);
            ObjectUtils.updateByPassingValidation(conLine);
            
            Test.stopTest();
        }
    }
}