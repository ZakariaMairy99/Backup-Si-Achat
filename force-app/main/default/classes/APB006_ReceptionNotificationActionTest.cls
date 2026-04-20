/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  APB006_ReceptionNotificationAction test class
*/
@IsTest
public class APB006_ReceptionNotificationActionTest {
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

    @isTest
    public static void ReceptionNotificationActionTest(){   
        System.runAs(testUser) {
            // insert data 
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
           
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME , 'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);

            OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true); 
           	// change createdDate to respect a validation rule "V03_CheckReceptionCreationDate" on Reception__c
            Test.setCreatedDate(ord.Id, DateTime.newInstance(20,09,16));
            ObjectUtils.updateByPassingValidation(ord); 
            PurchasingLine__c[] pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id , RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM004_PurchasingLine.SOBJECT_API_NAME ,'PurchasingLineWithCatalog') ),2, 
                                                                                         'TestFactoryDefaults.PurchasingLineDefaults',true);
            OrderForm__c ord1 =[SELECT Id , CreatedDate FROM OrderForm__c Limit 1];
            System.debug(' ord created date '+ord1.CreatedDate);
            Reception__c rec = (Reception__c)TestFactory.createSObject(new Reception__c(CurrencyIsoCode='MAD',purchaseOrder__c = da.Id, OrderForm__c = ord.Id  ,
                                                                                        ReceptionDate__c = Date.newInstance(2020 , 09 , 20), Status__c = EM006_Reception.STATUS_BEING_VALIDATED), 
                                                                       'TestFactoryDefaults.ReceptionDefaults',true);
            Test.startTest();
            APB006_ReceptionNotificationAction crcb = new  APB006_ReceptionNotificationAction();
            Id batchId = Database.executeBatch(crcb,200);
            Test.stopTest();
            List<Reception__c> recep = Database.query(EM006_Reception.getNotifactionAction(EM006_Reception.SOBJECT_API_NAME));
            System.debug(' recep '+recep);
            System.assertEquals(recep.size() , 1);
            
        }
    }
}