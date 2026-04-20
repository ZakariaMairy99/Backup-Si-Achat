/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description ManageReceptionController test class
*/
@IsTest
public class ManageReceptionControllerTest {
    static User testUser;
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName(EM002_PurchaseOrder.SOBJECT_API_NAME, EM002_PurchaseOrder.HORS_CATALOGUE_RECORD_TYPE_DEV_NAME);
    static Account acc ;
    static Entity__c ent ;
    static VATCode__c tva ;
    static PurchaseOrder__c da , da2 ;
    static OrderForm__c ord , ord2 ;
    static PurchasingLine__c[] pl , pl2 ;
    static Reception__c rec ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            // PurchaseOrder receptionBy Quantite
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(CurrencyIsoCode='MAD',Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
            
            
            pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ),2, 
                                                                                         'TestFactoryDefaults.PurchasingLineDefaults',true);
            
            
            rec = (Reception__c)TestFactory.createSObject(new Reception__c(CurrencyIsoCode='MAD',purchaseOrder__c = da.Id, OrderForm__c = ord.Id , Status__c = ManageReceptionController.STATUS_ENCOURS_CREATION ), 'TestFactoryDefaults.ReceptionDefaults',true);
            
        }
    } 

    @IsTest
    public static void  getReceptionTest() {
        System.runAs(testUser) {
            Test.startTest();
            id  createdRece = ManageReceptionController.getReception(ord.Id , System.today() ,true );
            Test.stopTest();
            System.assertEquals(createdRece != null , true); 
        }
    }
    @IsTest
    public static void  getReceptionExceptionCaseTest() {
        System.runAs(testUser) {
            Test.startTest();
            try{
                id  createdRece = ManageReceptionController.getReception(ord.Id , System.today().addYears(-2) ,true );
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
        }
    }
    @IsTest
    public static void  checkOFReceptionsFalseCaseTest() {
        System.runAs(testUser) {
            Test.startTest();
            Boolean result = ManageReceptionController.checkOFReceptions(testUser.Id);
            Test.stopTest();
            System.assertEquals(result  , false); 
        }
    }
    @IsTest
    public static void  checkOFReceptionsTest() {
        System.runAs(testUser) {
            Test.startTest();
            Boolean result = ManageReceptionController.checkOFReceptions(ord.Id);
            Test.stopTest();
            System.assertEquals(result  , true); 
        }
    }
}