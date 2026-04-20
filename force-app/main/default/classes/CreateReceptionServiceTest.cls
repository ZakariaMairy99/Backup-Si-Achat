/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description CreateReceptionService test class
*/
@IsTest
public class CreateReceptionServiceTest {
    static User testUser;
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    @testSetup 
    static void setup() {
        System.runAs(testUser) {
            
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            // PurchaseOrder receptionBy Quantite
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
            OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(CurrencyIsoCode='MAD',Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
            
            
            PurchasingLine__c[] pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ),2, 
                                                                                         'TestFactoryDefaults.PurchasingLineDefaults',true);
            
            // PurchaseOrder receptionBy Montant
            PurchaseOrder__c da2 = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id , ReceptionBy__c = 'Montant'), 
                                                                               'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
            OrderForm__c ord2 = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(CurrencyIsoCode='MAD',Provider__c = acc.Id, PurshaseOrder__c = da2.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
            
            
            PurchasingLine__c[] pl2 =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da2.Id , TVACode__c = tva.Id, OrderForm__c = ord2.Id,Entity__c = ent.Id ),2, 
                                                                                          'TestFactoryDefaults.PurchasingLineDefaults',true);
            
            
        }
    }
    
    
    @IsTest
    public static void  createReceptionCloseReceptionCaseTest() {
        Id recId = [SELECT Id FROM OrderForm__c LIMIT 1].Id;
        System.runAs(testUser) {
            Test.startTest();
            id  createdRece = CreateReceptionService.createReception(recId , System.today() ,true );
            Test.stopTest();
            System.assertEquals(createdRece != null , true); 
        }
    }
    @IsTest
    public static void  createReceptionTest() {
        Id recId = [SELECT Id FROM OrderForm__c LIMIT 1].Id;
        System.runAs(testUser) {
            Test.startTest();
            id  createdRece = CreateReceptionService.createReception(recId , System.today() ,false );
            Test.stopTest();
            System.assertEquals(createdRece != null , true); 
        }
    }
    @IsTest
    public static void  createReceptionReceptionByMontantTest() {
        Id recId = [SELECT Id FROM OrderForm__c LIMIT 1 OFFSET 1].Id;
        
        System.runAs(testUser) {
            Test.startTest();
            id  createdRece = CreateReceptionService.createReception(recId , System.today() ,false );
            Test.stopTest();
            System.assertEquals(createdRece != null , true); 
        }
    }
    @IsTest
    public static void  createReceptionNullCaseTest() {
        
        System.runAs(testUser) {
            Test.startTest();
            id  createdRece = CreateReceptionService.createReception(testUser.Id , System.today() ,false );
            Test.stopTest();
            System.assertEquals(createdRece , null); 
        }
    }
}