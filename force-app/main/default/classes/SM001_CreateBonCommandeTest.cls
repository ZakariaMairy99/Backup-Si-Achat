/*D&A TECHNOLOGIES
*@in progress
*/
@isTest
public class SM001_CreateBonCommandeTest {
    
    static Id AvecCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Avec_Catalogue');
    static Id avecCatalogue_PurchasingLine_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchasingLine__c', 'PurchasingLineWithCatalog');
    
    static User testUser;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

    @IsTest
    public static void  createBonCommandeTest() {
        
        System.runAs(testUser){
            //insert supplier
            Account acc = (Account)TestFactory.createSObject(new Account(EmailPrincipale__c='saraAinane@test.com',EmailsSecondaires__c='saraAinane@test.com'), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(EntityCode__c='MA01'), 'TestFactoryDefaults.EntityeDefaults',true);
            
            //insert purchaseOrder
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(RecordTypeId = AvecCatalogue_RECORDTYPEID,Status__c='En cours de création', Entity__c = ent.Id), 
                                                                                      'TestFactoryDefaults.PurchaseOrderDefaults',true);
             
            CostCenter__c cc1 =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id ,CostCenterCode__c='11OA99',Name='11OTAC - (TEST)' ), 'TestFactoryDefaults.CostCenterDefaults',true);
           
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id , Name='12049901 - IT Consulting - Project' ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            Budget__c bud1 =  (Budget__c)TestFactory.createSObject(new Budget__c( CostCenter__c = cc1.Id , BudgetAmount__c = 5000000 ,
                                                                                 Entity__c= ent.Id ,PurchaseFamilyCode__c=pfc.Id, Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            
            
            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);
            //code tva 
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);

            //insert purchase Line 
            PurchasingLine__c pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id ,Budget__c=bud1.Id ,CostCenter__c = cc1.Id ,TVACode__c = tva.Id
                                                                                                               , PurchaseFamilyCode__c=pfc.Id,Entity__c = ent.Id , RecordTypeId = avecCatalogue_PurchasingLine_RECORDTYPEID),
                                                                                         'TestFactoryDefaults.PurchasingLineDefaults',true);

            //Map<Id,PurchaseOrder__c> oldMap = new Map<ID, PurchaseOrder__c>(newPO);
            da.Status__c = EM002_PurchaseOrder.STATUS_VALIDEE;
            //ObjectUtils.updateByPassingValidation(da);
            System.debug('fin=============================================');
            map<Id,PurchaseOrder__c> oldMap = new map<Id,PurchaseOrder__c>((List<PurchaseOrder__c>)ObjectUtils.getRecordById('PurchaseOrder__c','Id,status__c',new Set<Id>{da.Id}));
            //Test.startTest();
                SM001_CreateBonCommande.createBonCommande(new List<PurchaseOrder__c>{da},oldMap);
            //Test.stopTest(); 
        }
    }
    
    @IsTest
    public static void  generateBonCommande() {
        system.debug('>>> TEST METHOD generateBonCommande<<<');
        //set up test data
        list<PurchaseOrder__c> newPO ;
        System.runAs(testUser){
            //insert supplier
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert purchaseOrder
            PurchaseOrder__c[] da = (PurchaseOrder__c[])TestFactory.createSObjectList(new PurchaseOrder__c(	RecordTypeId = AvecCatalogue_RECORDTYPEID,Status__c='En cours de création', Entity__c = ent.Id), 
                                                                                      10,'TestFactoryDefaults.PurchaseOrderDefaults',true);
            //code tva 
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            // insert order form
            OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da[2].Id  ), 
                                                                       'TestFactoryDefaults.OrderFormDefaults',true);
            Set<Id> bcIds=new Set<Id>();
            Test.startTest();
            SM001_CreateBonCommande.generateBonCommande(bcIds);
            Test.stopTest(); 
           
        }
    }
    
}