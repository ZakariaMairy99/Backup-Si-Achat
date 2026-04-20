/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description ApprovalProcessActionsController test class
*/
@IsTest
public class OrderFormReceptionsControllerTest {
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName(EM002_PurchaseOrder.SOBJECT_API_NAME, EM002_PurchaseOrder.HORS_CATALOGUE_RECORD_TYPE_DEV_NAME);
    static User testUser;
    static Account acc;
    static Entity__c ent ;
    static PurchaseOrder__c da;
    static OrderForm__c ord ;
    static VATCode__c tva ;
    static PurchasingLine__c pl ;
    static Reception__c rec ;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
           
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
           
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ), 
                                                                                 'TestFactoryDefaults.PurchasingLineDefaults',true);
            
            rec = (Reception__c)TestFactory.createSObject(new Reception__c(purchaseOrder__c = da.Id, OrderForm__c = ord.Id ,Status__c= EM006_Reception.STATUS_VALIDE ), 'TestFactoryDefaults.ReceptionDefaults',true);
            
        }
    } 

    @IsTest
    public static void getPossibleReceptionsByOrderFormTest(){

        System.runAs(testUser) {
            Test.startTest();
            List<Reception__c> receptions = OrderFormReceptionsController.getPossibleReceptionsByOrderForm(ord.Id);
            Test.stopTest();
            System.assertEquals(receptions.size() , 1 );
        }   
    } 
    
}