// D&A TECHNOLOGIES
// In Progress 
 
@isTest
public class SM025_CodeImmoTriggerHandlerTest {
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
 
    @IsTest
    public static void  getListByIdsTest() {
        //List <AssetCode__c> assets;
        Map <Id,AssetCode__c> mapAsset =new  Map <Id,AssetCode__c>() ;
        System.runAs(testUser) {
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);

            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);       
            asset.put('statut__c',EM030_AssetCode.STATUS_EN_COURS);
            mapAsset.put(asset.Id,asset);
            System.debug('asset'+asset);
            Test.startTest();
            asset.put('immoCode__c','012345678901');
            update asset;
            SM025_CodeImmoTriggerHandler.CodeImmoBeforeUpdateTriggerHandler(new List<AssetCode__c>{asset},mapAsset);
            Test.stopTest();
            System.assertEquals(asset.immoCode__c,'012345678901');
        }
    }
    @IsTest
    public static void  getListByIdsElseTest() {
        
        Map <Id,AssetCode__c> mapAsset =new  Map <Id,AssetCode__c>() ;
        System.runAs(testUser) {
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);

            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);       
            asset.put('statut__c',EM030_AssetCode.STATUS_EN_COURS);
            asset.put('Description__c',Label.SM025_CodeImmobilisationTriggerHandlerDescription);
            mapAsset.put(asset.Id,asset);
            System.debug('asset'+asset);
            Test.startTest();
            asset.put('immoCode__c','012345678901');
            update asset;
            SM025_CodeImmoTriggerHandler.CodeImmoBeforeUpdateTriggerHandler(new List<AssetCode__c>{asset},mapAsset);
            Test.stopTest();
            System.assertEquals(asset.immoCode__c,'012345678901');
        }
    }
    
    @IsTest
    public static void  createTaskTestTest(){
        System.runAs(testUser) {
            List <AssetCode__c> listAsset=new list<AssetCode__c>();
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);

            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);       
            listAsset.add(asset);
            Test.startTest();
            SM025_CodeImmoTriggerHandler.createTask(listAsset);
            Test.stopTest();  
        }}
}