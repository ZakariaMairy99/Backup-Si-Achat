/**
* @author D&A TECHNOLOGIES
* @date Création 
* @updated by D&A TECHNOLOGIES
* @updated by D&A TECHNOLOGIES
* @updated by D&A TECHNOLOGIES
*/ 
@isTest
public class EM016_InvoiceLineTest {
    
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static Account acc ;
    static Entity__c ent ;
    static  VATCode__c tva ;
    static  PurchaseOrder__c da ;
    static  OrderForm__c ord ;
    static PurchasingLine__c pl ;
    static Contract__c con ;
    static Invoice__c inv ;
    static   ContractLine__c conLine ;
    static  InvoiceLine__c[] invLine;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            acc = (Account)TestFactory.createSObject(new Account(Country__c = 'MA'), 'TestFactoryDefaults.AccountDefaults',true);
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                             'TestFactoryDefaults.PurchaseOrderDefaults',true);
            
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 
                                                          'TestFactoryDefaults.OrderFormDefaults',true);
            pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id ,Entity__c = ent.Id  ),
                                                               'TestFactoryDefaults.PurchasingLineDefaults',true);
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id), 'TestFactoryDefaults.ContratDefaults',true);
            inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c( recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                        Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id , PaymentMethod__c ='B'), 'TestFactoryDefaults.InvoiceDefaults',true);
            conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id , TVACode__c = tva.Id,Entity__c = ent.Id), 'TestFactoryDefaults.ContractLineDefaults',true);                        
            
            invLine = (InvoiceLine__c[])TestFactory.createSObjectList(new InvoiceLine__c(Invoice__c = inv.Id,	TVACode__c= tva.Id,PurchasingLine__c = pl.Id , UnitPriceHT__c =300 , Quantity__c=2 
                                                                                         ,ContractLine__c = conLine.Id , Entity__c = ent.Id ),2, 'TestFactoryDefaults.InvoiceLineDefaults',true);
        }}
    
    
    @isTest
    public static void getTotalAmountOfPurchasingLineByInvoicesTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            Id invoice = inv.Id;
            AggregateResult[] res = EM016_InvoiceLine.getTotalAmountOfPurchasingLineByInvoices(new Set<ID>{invoice});
            System.debug('testsaraaaa'+res);
            Test.stopTest();
            System.assertEquals(res.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getTotalAmountOfContractLineByInvoicesTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            AggregateResult[] res2 = EM016_InvoiceLine.getTotalAmountOfContractLineByInvoices(new Set<ID>{con.Id});
            Test.stopTest();
            System.debug(res2.size() +'size');
            //expecting list of one invoice 
            System.assertEquals(res2.size(), 0); 
        }
    }
    
    @IsTest
    public static void  getTotalAmountOfOrderFormByInvoicesTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            AggregateResult[] res3 = EM016_InvoiceLine.getTotalAmountOfOrderFormByInvoices(new Set<ID>{ord.Id});
            Test.stopTest();
            // System.debug(res2.size() +'size');
            //expecting list of one invoice 
            System.assertEquals(res3.size(), 0); 
        }
    }
    
    @IsTest
    public static void  getListByInvoiceIdsTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            List<InvoiceLine__c> res4 = EM016_InvoiceLine.getListByInvoiceIds(NEW Set<Id>{inv.Id});
            Test.stopTest();
            
            System.assertEquals(res4.size(), 2); 
        }
    }
    
    
    @IsTest
    public static void  getListNoGeneratedLinesWithInvoicesIdsTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<InvoiceLine__c> invLineList = EM016_InvoiceLine.getListNoGeneratedLinesWithInvoicesIds(new Set<Id>{invLine[0].Id});
            Test.stopTest();
            
            System.assertEquals(invLineList.size(), 0); 
        }
    }
    
    
    @IsTest
    public static void  getListByIdsTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<InvoiceLine__c> invLineList = EM016_InvoiceLine.getListByIds(new Set<Id>{invLine[0].Id});
            Test.stopTest();
            
            System.assertEquals(invLineList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByContractLineIdTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<InvoiceLine__c> invLineList = EM016_InvoiceLine.getListByContractLineId(new Set<Id>{conLine.Id});
            Test.stopTest();
            
            System.assertEquals(invLineList.size(), 2); 
        }
    }
}