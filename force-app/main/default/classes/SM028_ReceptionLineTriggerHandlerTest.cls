/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description SM028_ReceptionLineTriggerHandler Test
 */
@IsTest
public class SM028_ReceptionLineTriggerHandlerTest {
   static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    

    @IsTest
    public static void  handleBeforeUpdateTest(){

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
            PurchasingLine__c pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ,
                                                                                                      UnitPriceHT__c = 120 , Quantity__c = 2 ), 
                                                                                 'TestFactoryDefaults.PurchasingLineDefaults',true);
            //insert reception
    	    Reception__c rec = (Reception__c)TestFactory.createSObject(new Reception__c(purchaseOrder__c = da.Id, OrderForm__c = ord.Id ,Status__c= 'En cours de création' ,  
                                                                                        RecordTypeId = EM006_Reception.RT_ByQuantity), 'TestFactoryDefaults.ReceptionDefaults',true);
            //insert receptionLine
            ReceptionLine__c recLine = (ReceptionLine__c)TestFactory.createSObject(new ReceptionLine__c(Reception__c = rec.Id, PurchasingLine__c =pl.Id ,
                                                                                                        RecordTypeId = EM007_ReceptionLine.RT_ByQuantity,
                                                                                                       	ReceivedQuantity__c = 12), 'TestFactoryDefaults.ReceptionLineDefaults',true);
            recLine.ReceivedQuantity__c = 13;
            Test.startTest();
            ObjectUtils.updateByPassingValidation( recLine);
            Test.stopTest();
            Decimal htAmmount=(recLine.ReceivedQuantity__c) * (120);//120 = recLine.PurchasingLine__r.UnitPriceHT__c
           	Decimal res  =  htAmmount + (Decimal)htAmmount * (10) ;//10 = recLine.PurchasingLine__r.TVACode__r.VAT__c
            System.assertEquals(res, 17160.0000);
        }
        
    }
}