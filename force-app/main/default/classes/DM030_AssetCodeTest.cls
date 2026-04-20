//D&A TECHNOLOGIES 

@isTest
public class DM030_AssetCodeTest {
    static User testUser;
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static Account acc ;
    static Entity__c ent;
    static AssetCode__c asset;
    static Contract__c pricingConditionsContrat ;
    static ContractLine__c pricingConditionsConLine;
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
             asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(  Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);            
            //Contract avec Code Immobilisation            
             pricingConditionsContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                                          RecordTypeId = EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID), 
                                                                                          'TestFactoryDefaults.ContratDefaults',true);
            //insert contractLine
             pricingConditionsConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = pricingConditionsContrat.Id ,Entity__c = ent.Id , 
                                                                                                                       RecordTypeId =  EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID,AssetNumber__c=asset.Id),
                                                                                                   'TestFactoryDefaults.ContractLineDefaults',true);
         }
    } 
    
    @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        System.runAs(testUser) { 
           // AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(), 'TestFactoryDefaults.AssetCodeDefaults',true);
            Test.startTest();
            
            List<AssetCode__c> assetList = DM030_AssetCode.getListByIds(new Set<ID>{asset.Id} );
            
            Test.stopTest();
            
            System.assertEquals(assetList.size(), 1);
            
        }
    }
    
    @IsTest
    public static void  getListWithContractLineByIds() {
        //set up test data
        System.runAs(testUser) { 
            Test.startTest();
            List<AssetCode__c> assetList = DM030_AssetCode.getListWithContractLineByIds(new Set<ID>{asset.Id} );
            List<AssetCode__c> assets=DM030_AssetCode.getListWithContractLineByIds(new Set<ID>{});
            Test.stopTest();   
            System.assertEquals(assetList.size(), 1);
            System.assertEquals(assets.size(),0);
            
        }
    }
    
    @IsTest
    public static void  getListWithPLByIds() {
        //set up test data
        System.runAs(testUser) {
           
            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c( Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);
            
            
            Test.startTest();
            
            List<AssetCode__c> assetList = DM030_AssetCode.getListWithPLByIds(new Set<ID>{asset.Id} );
            System.debug('getListWithPLByIds'+assetList);
            List<AssetCode__c> assets=DM030_AssetCode.getListWithPLByIds(new Set<ID>{});
            
            
            Test.stopTest();
            
            System.assertEquals(assetList.size(), 1);
            System.assertEquals(assets.size(), 0);
            
        }
    }
    
}