/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description
 */ 
@IsTest
public with sharing class SM020_ManageCurrenciesTest {
    static User testUser;
    static PurchaseOrder__c da;
    static PurchasingLine__c pl;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            //insert supplier
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert purchaseOrder
    	    da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	CurrencyIsoCode='MAD' ,Supplier__c = acc.Id, RecordTypeId = EM002_PurchaseOrder.RT_HORS_CATALOGUE , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            //code tva 
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            //insert purchase Line 
            pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(CurrencyIsoCode='EUR' ,PurchaseOrder__c = da.Id , TVACode__c = tva.Id,Entity__c = ent.Id ), 
                                                                                          'TestFactoryDefaults.PurchasingLineDefaults',true);
        }
    }


    @IsTest
    public static void  takeCurrencyFromParentRecordTest() {
        System.runAs(testUser){
            Test.startTest();
                List<PurchasingLine__c> listResltObjs = SM020_ManageCurrencies.takeCurrencyFromParentRecord(new List<PurchasingLine__c>{pl}, 'PurchaseOrder__c', 'PurchaseOrder__c');
                System.assert(listResltObjs.get(0).CurrencyIsoCode == da.CurrencyIsoCode);
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void  getCorporateISOTest() {
        System.runAs(testUser){
            Test.startTest();
				String	corporateISO = SM020_ManageCurrencies.getCorporateISO();
            Test.stopTest();
            System.assertEquals( corporateISO  , 'MAD');
        }
    }
	    
    @IsTest
    public static void  getUserISOTest() {
        System.runAs(testUser){
            Test.startTest();
				 String userISO = SM020_ManageCurrencies.getUserISO();
            Test.stopTest();
                 System.assertEquals( userISO  , 'MAD');

        }
    }
    @IsTest
    public static void convertToCorporateCurrencyTest() {
        System.runAs(testUser){
            Test.startTest();
				 Decimal convertedCurrency= SM020_ManageCurrencies.convertToCorporateCurrency(120, 'EUR');
            Test.stopTest();
                 System.assert( convertedCurrency != 120);

        }
    }

}