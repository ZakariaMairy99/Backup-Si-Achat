/*
* @File Name        :  SM010_PurchaseOrderTriggerHandlerTest 
* @Description      :  Service manager Test  010 (Handler) for Purchase Order trigger.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
@isTest
public class SM010_PurchaseOrderTriggerHandlerTest {
    static User testUser;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;	
    } 
    
    @IsTest
    public static void  decreaseEngagedBudgetTest() {
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME ,  'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true); 
            Budget__c bud1 =  (Budget__c)TestFactory.createSObject(new Budget__c(PurchaseFamilyCode__c = pfc.Id ,CommittedAmount__c=5000000 ,CostCenter__c = cc.Id , BudgetAmount__c = 5000000 ,
                                                                                 Entity__c= ent.Id , Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            
            PurchasingLine__c[] pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id ,PurchaseFamilyCode__c=pfc.Id, Budget__c=bud1.Id,TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id , RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM004_PurchasingLine.SOBJECT_API_NAME , 'PurchasingLineWithCatalog') ),2, 
                                                                                         'TestFactoryDefaults.PurchasingLineDefaults',true);
            Map<Id,PurchaseOrder__c> mapRejectedPO =new Map<Id,PurchaseOrder__c>();
            mapRejectedPO.put(da.Id, da);
            Test.startTest();
            SM010_PurchaseOrderTriggerHandler.decreaseEngagedBudget(mapRejectedPO);
            Test.stopTest();
            System.assertEquals(bud1.CommittedAmount__c, 5000000);
        }
    }
    
    @IsTest
    public static void  affectDefaultSupplierTest() {
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME ,  'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true); 
            Budget__c bud1 =  (Budget__c)TestFactory.createSObject(new Budget__c(PurchaseFamilyCode__c = pfc.Id ,CommittedAmount__c=5000000 ,CostCenter__c = cc.Id , BudgetAmount__c = 5000000 ,
                                                                                 Entity__c= ent.Id , Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            
            PurchasingLine__c[] pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id ,PurchaseFamilyCode__c=pfc.Id, Budget__c=bud1.Id,TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id , RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM004_PurchasingLine.SOBJECT_API_NAME , 'PurchasingLineWithCatalog') ),2, 
                                                                                         'TestFactoryDefaults.PurchasingLineDefaults',true);
            Map<Id,PurchaseOrder__c> mapRejectedPO =new Map<Id,PurchaseOrder__c>();
            mapRejectedPO.put(da.Id, da);
            Test.startTest();
            SM010_PurchaseOrderTriggerHandler.affectDefaultSupplier(mapRejectedPO);
            Test.stopTest();
             System.assertEquals(da.Supplier__c, acc.Id);
        }
    }
    
    
}