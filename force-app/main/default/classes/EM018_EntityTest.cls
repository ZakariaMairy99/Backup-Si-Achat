/**
* @File Name        :  EM018_EntityTest
* @Description      :  Entity Manager 018 : Gestion de l'objet Entity__c.
* @Author           :   Team test
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
@isTest
public with sharing class EM018_EntityTest {
    static User testUser;
    static  Entity__c entity , entity2 ;
    static AssetCode__c assetCode;
    static Account acc;
    static Contract__c  milestoneContrat;
    static   PurchaseOrder__c da;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            entity = (Entity__c)TestFactory.createSObject(new Entity__c(),'TestFactoryDefaults.EntityeDefaults',true);
            entity2 = (Entity__c)TestFactory.createSObject(new Entity__c(),'TestFactoryDefaults.EntityeDefaults',true);
            assetCode = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c=entity.id), 'TestFactoryDefaults.AssetCodeDefaults',true);
           milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = entity.Id , 
                                                                                      RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID ,
                                                                                      WithRas__c = true , RASAmount__c = 100  ), 
                                                                      'TestFactoryDefaults.ContratDefaults',true); 
             da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( Entity__c = entity.Id,
                                                                          RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME ,
                                                                          'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
        }
    }
    
    
    @IsTest
    public static void  getMapListByPaysTest() {
        System.runAs(testUser) {
            Test.startTest();
            Map<String,List<Entity__c>> EntityMap = EM018_Entity.getMapListByPays(new Set<String>{entity.Pays__c});
            Test.stopTest();
            System.assertEquals(EntityMap.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getMapListByAnExistingPaysTest() {
        System.runAs(testUser) {
            Test.startTest();
            Map<String,List<Entity__c>> EntityMap2 = EM018_Entity.getMapListByPays(new Set<String>{entity2.Pays__c});
            
            Test.stopTest();
            System.assertEquals(EntityMap2.size(), 1); 
        }
    }
    @IsTest
    public static void getListByIdsTest(){
        System.runAs(testUser){
            Id Entite = entity.Id;
            Test.startTest();	     
            List<Entity__c> EntityList = EM018_Entity.getListByIds(new Set<ID>{entity.Id});
            Test.stopTest();
            System.assertEquals(EntityList.size(), 1);
        }
    }
   @IsTest
    public static void getMapEntityWithAssetCodeIdTest(){
        System.runAs(testUser){
            Test.startTest();	     
            Map<Id , Entity__c> EntityList = EM018_Entity.getMapEntityWithAssetCodeId(new List<AssetCode__c>{assetCode});
            Test.stopTest();
            System.assertEquals(EntityList.size(), 1);
        }
    }
     @IsTest
    public static void getMapEntityWithContractIdTest(){
        System.runAs(testUser){
            Test.startTest();	     
            Map<Id , Entity__c> EntityList = EM018_Entity.getMapEntityWithContractId(new List<Contract__c>{milestoneContrat});
            Test.stopTest();
            System.assertEquals(EntityList.size(), 1);
        }
    }
         @IsTest
    public static void getMapEntityWithPOIdTest(){
        System.runAs(testUser){
            Test.startTest();	     
            Map<Id , Entity__c> EntityList = EM018_Entity.getMapEntityWithPOId(new List<PurchaseOrder__c>{da});
            Test.stopTest();
            System.assertEquals(EntityList.size(), 1);
        }
    }
}