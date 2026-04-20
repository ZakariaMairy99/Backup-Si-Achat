/**
* @File Name        :  SM007_PurchasingLineTriggerHandlerTest
* @Description      :  Service manager 007 Test (Handler) for PurchasingLine trigger.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/ 

@isTest
public class SM007_PurchasingLineTriggerHandlerTest {
    static User testUser;
    static Entity__c ent;
    static  CostCenter__c cc2;
    static  Account acc;
    static  CostCenter__c cc;
    static  VATCode__c tva;
    static PurchaseOrder__c da;
    static PurchaseFamilyCode__c pfc;
    static  Budget__c bud2;
    static AssetCode__c asset;
    static PurchasingLine__c[] pl;
    static PurchasingLine__c plp;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;	
        System.runAs(testUser){
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(EntityCode__c='MA01'), 'TestFactoryDefaults.EntityeDefaults',true);
            
            cc2 =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id ,Name='	11OTAK - (TAKAFUL)',CostCenterCode__c='11O101' ), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                  RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME ,  'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id , Name='12049901 - IT Consulting - Project' ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            bud2 =  (Budget__c)TestFactory.createSObject(new Budget__c(PurchaseFamilyCode__c = pfc.Id, CostCenter__c = cc2.Id ,CommittedAmount__c=500000, BudgetAmount__c = 9000000 ,
                                                                       Entity__c= ent.Id  , Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c= ent.Id ), 'TestFactoryDefaults.AssetCodeDefaults',true);
            pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id ,PurchaseFamilyCode__c=pfc.Id, Budget__c=bud2.Id,TVACode__c = tva.Id, Entity__c = ent.Id , RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM004_PurchasingLine.SOBJECT_API_NAME , 'PurchasingLineWithCatalog') ),2, 
                                                                     'TestFactoryDefaults.PurchasingLineDefaults',true);
            plp  =(PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id ,PurchaseFamilyCode__c=pfc.Id, Budget__c=bud2.Id,TVACode__c = tva.Id,AssetCode__c=asset.Id, Entity__c = ent.Id , RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM004_PurchasingLine.SOBJECT_API_NAME , 'PurchasingLineWithCatalog') ), 
                                                               'TestFactoryDefaults.PurchasingLineDefaults',true);
        }
    } 

    
    @IsTest
    public static void  checkAssetCodeValidityTest() {
        System.runAs(testUser){           
            Map< PurchasingLine__c,Id> mapPL =new Map<PurchasingLine__c,Id>();
            Map<Id,AssetCode__c> mapAsset=new Map<Id,AssetCode__c>{asset.Id =>asset};
                Test.startTest();
            SM007_PurchasingLineTriggerHandler.checkAssetCodeValidity(mapPL);
            Test.stopTest();
        }
        
    }

    

}