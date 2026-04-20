//D&A TECHNOLOGIES 
//last modified 
@isTest
public class EM030_AssetCodeTest {
    static User testUser;
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        System.runAs(testUser) {
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);

            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);
            Test.startTest();
            
            List<AssetCode__c> assetList = EM030_AssetCode.getListByIds(new Set<ID>{asset.Id} );
            
            Test.stopTest();
            
            System.assertEquals(assetList.size(), 1);
            
        }
    }
    
    @IsTest
    public static void  getListWithContractLineByIds() {
        //set up test data
        System.runAs(testUser) { 
            //insert acc
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);
            
            //Contract avec Code Immobilisation
            
            Contract__c pricingConditionsContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                                          RecordTypeId = EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID), 
                                                                                          'TestFactoryDefaults.ContratDefaults',true);
            //insert contractLine
            ContractLine__c pricingConditionsConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = pricingConditionsContrat.Id ,Entity__c = ent.Id , 
                                                                                                                       RecordTypeId =  EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID,AssetNumber__c=asset.Id),
                                                                                                   'TestFactoryDefaults.ContractLineDefaults',true);
            Test.startTest();
            
            List<AssetCode__c> assetList = EM030_AssetCode.getListWithContractLineByIds(new Set<ID>{asset.Id} );
            List<AssetCode__c> assets=EM030_AssetCode.getListWithContractLineByIds(new Set<ID>{});
            Test.stopTest();
            
            System.assertEquals(assetList.size(), 1);
          
            
        }
    }
    
    @IsTest
    public static void  getListWithPLByIds() {
        //set up test data
        System.runAs(testUser) {
            //insert Supplier
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
            OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
            //code tva 
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            //insert purchase Line 
            PurchasingLine__c pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ), 
                                                                                 'TestFactoryDefaults.PurchasingLineDefaults',true);
            
            
            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);
            
            
            Test.startTest();
            
            List<AssetCode__c> assetList = EM030_AssetCode.getListWithPLByIds(new Set<ID>{asset.Id} );
            System.debug('getListWithPLByIds'+assetList);
            List<AssetCode__c> assets=EM030_AssetCode.getListWithPLByIds(new Set<ID>{});
            
            
            Test.stopTest();
            
            System.assertEquals(assetList.size(), 1);
           
            
        }
    }
    
}