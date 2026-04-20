/**
* @author D&A TECHNOLOGIES

*/ 
@isTest
public class DM016_InvoiceLineTest {
	
   static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static{
    	//Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }
    
    @testSetup static void setup() {
        System.runAs(testUser) {
        //insert supplier
        Account acc = (Account)TestFactory.createSObject(new Account(Country__c = 'MA'), 'TestFactoryDefaults.AccountDefaults',true);
        //insert entity
        Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
        //insert purchaseOrder
    	PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                          'TestFactoryDefaults.PurchaseOrderDefaults',true);
        //code tva 
        VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
        // insert order form
        OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 
                                                                   'TestFactoryDefaults.OrderFormDefaults',true);
        //insert purchase Line 
        PurchasingLine__c pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id, Entity__c = ent.Id ),
                                                                     'TestFactoryDefaults.PurchasingLineDefaults',true);
        Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id ,  Entity__c = ent.Id), 'TestFactoryDefaults.ContratDefaults',true);

            
        Invoice__c invoice =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
       										Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id), 'TestFactoryDefaults.InvoiceDefaults',true);

        InvoiceLine__c invLine = (InvoiceLine__c)TestFactory.createSObject(new InvoiceLine__c(Invoice__c = invoice.Id,	TVACode__c= tva.Id,PurchasingLine__c = pl.Id , UnitPriceHT__c = 1230 , Quantity__c=12 , Entity__c = ent.Id ), 'TestFactoryDefaults.InvoiceLineDefaults',true);
 
        ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id , TVACode__c = tva.Id  , Entity__c = ent.Id), 'TestFactoryDefaults.ContractLineDefaults',true);
		System.debug('line'+conline);
        }
    }
    
    @isTest
    public static void  getTotalAmountOfPurchasingLineByInvoicesTest() {
       //set up test data
        Id invId = [SELECT Id FROM Invoice__c LIMIT 1].Id;
       
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	AggregateResult[] res = DM016_InvoiceLine.getTotalAmountOfPurchasingLineByInvoices(new Set<ID>{invId});
            Test.stopTest();
            //expecting list of one invoice 
            System.assertEquals(res.size(), 1); 
         }
    }
    
      @IsTest
    public static void  getTotalAmountOfContractLineByInvoicesTest() {
       //set up test data
        Id invId = [SELECT Id FROM Invoice__c ].Id;
        
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	AggregateResult[] res2 = DM016_InvoiceLine.getTotalAmountOfContractLineByInvoices(new Set<ID>{invId});
            Test.stopTest();
            System.debug(res2.size() +'size');
            //expecting list of one invoice 
           System.assertEquals(res2.size(), 0); 
         }
    }
    
      @IsTest
    public static void  getTotalAmountOfOrderFormByInvoicesTest() {
       //set up test data
        Id ordId = [SELECT Id FROM Invoice__c LIMIT 1].Id;
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	AggregateResult[] res3 = DM016_InvoiceLine.getTotalAmountOfOrderFormByInvoices(new Set<ID>{ordId});
            Test.stopTest();
           // System.debug(res2.size() +'size');
            //expecting list of one invoice 
           System.assertEquals(res3.size(), 1); 
         }
    }
		@IsTest
    public static void  getListByInvoiceIdsTest() {
       //set up test data
        Id invcId = [SELECT Id FROM Invoice__c LIMIT 1].Id;
        System.runAs(testUser) {
	    	//test getListByBCIdsTest as an administrator user 
	    	Test.startTest();
        	List<InvoiceLine__c> res4 = DM016_InvoiceLine.getListByInvoiceIds(NEW Set<Id>{invcId});
            Test.stopTest();
           // System.debug(res2.size() +'size');
            //expecting list of one invoice 
           System.assertEquals(res4.size(), 1); 
         }
    }
    
}