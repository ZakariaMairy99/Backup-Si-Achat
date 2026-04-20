//D&A TECHNOLOGIES
//in progress
@isTest
public class EM012_InvoiceTest {
    
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static Account acc;
    static Entity__c ent ;
    static  PurchaseOrder__c da;
    static VATCode__c tva ;
    static OrderForm__c ord;
    static PurchasingLine__c pl ;
    static Contract__c con ;
    static ContractLine__c conLine ;
    static Invoice__c inv , inv2 ;
    static  InvoiceLine__c[] invLine ;
    static AssetCode__c asset;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            //code tva 
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            // insert order form
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true);
            //insert purchase Line 
            pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id , Entity__c = ent.Id ), 
                                                               'TestFactoryDefaults.PurchasingLineDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id), 'TestFactoryDefaults.ContratDefaults',true);
            // insert AsserCode
          	asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);

            //insert contractLine
            conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id , TVACode__c = tva.Id,Entity__c = ent.Id , AssetNumber__c = asset.Id ), 'TestFactoryDefaults.ContractLineDefaults',true);

            //insert Invoice
            inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(
                recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id , PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);
            //insert Invoice  Line
            inv2 =  (Invoice__c)TestFactory.createSObject(new Invoice__c(
                recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id , PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);
            
            invLine = (InvoiceLine__c[])TestFactory.createSObjectList(new InvoiceLine__c( Entity__c = ent.Id , Invoice__c = inv.Id,	TVACode__c= tva.Id,PurchasingLine__c = pl.Id
                                                                                         , UnitPriceHT__c =300 , Quantity__c=2 , AssetCode__c = asset.Id ),2, 'TestFactoryDefaults.InvoiceLineDefaults',true);
        }
    }
    
    
    @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> poList = EM012_Invoice.getListByIds(new Set<ID>{inv.Id});
            Test.stopTest();
            //expecting list of one Invoice 
            System.assertEquals(poList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByIdsByFilterTest() {
        //set up test data
        String filter = 'Id != null';
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> poList = EM012_Invoice.getListByIdsByFilter(new Set<ID>{inv.Id}, filter);
            Test.stopTest();
            //expecting list of one Invoice filtered by Id != null
            System.assertEquals(poList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getAllByFilterTest() {
        //set up test data
        String filter = 'ID != null';
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> poList = EM012_Invoice.getAllByFilter(filter);
            Test.stopTest();
            //expecting list of one Invoice fitlered by id != null
            System.assertEquals(poList.size(), 2); 
        }
    }
    
    
    //when relatedToId = 'Contract__c'
    @IsTest
    public static void  getRecordTypeIdByInvoiceRelatedToIdTest1() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            String recordTypeId = EM012_Invoice.getRecordTypeIdByInvoiceRelatedToId(con.Id);
            Test.stopTest();	
            //expecting recordtypeID of the record type ContractBaseInvoice in Invoices
            System.assertEquals(recordTypeId , ObjectUtils.recordTypeIdByDevName('Invoice__c','ContractBaseInvoice')); 
        }
    }
    
    //when relatedToId = 'OrderForm__c'
    @IsTest
    public static void  getRecordTypeIdByInvoiceRelatedToIdTest2() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            String recordTypeId = EM012_Invoice.getRecordTypeIdByInvoiceRelatedToId(ord.Id);
            Test.stopTest();	
            //expecting recordtypeID of the record type BasicInvoiceOrderForm in Invoices 
            System.assertEquals(recordTypeId , ObjectUtils.recordTypeIdByDevName('Invoice__c','BasicInvoiceOrderForm')); 
        }
    }
    
    //when relatedToId = 'Invoice__c'
    @IsTest
    public static void  getRecordTypeIdByInvoiceRelatedToIdTest3() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            String recordTypeId = EM012_Invoice.getRecordTypeIdByInvoiceRelatedToId(inv.Id);
            Test.stopTest();	
            //expecting recordtypeID of the record type Avoir in Invoices
            System.assertEquals(recordTypeId , ObjectUtils.recordTypeIdByDevName('Invoice__c','Avoir')); 
        }
    }
    
    @IsTest
    public static void  getMapInvoicesWithInvoiceLinesByIdsTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            Map<Id, List<InvoiceLine__c>> invMap = EM012_Invoice.getMapInvoicesWithInvoiceLinesByIds(new Set<ID>{inv.Id});
            Test.stopTest();	
            //expecting recordtypeID of the record type ContractBaseInvoice in Invoices
            System.assertEquals(invMap.size(), 1); 
        }
    }
    
    //when relatedToId = another sObject
    @IsTest
    public static void  getRecordTypeIdByInvoiceRelatedToIdTest4() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            String recordTypeId = EM012_Invoice.getRecordTypeIdByInvoiceRelatedToId(tva.Id);
            Test.stopTest();	
            //expecting recordtypeID of the record type InvoiceNoPo in Invoices
            System.assertEquals(recordTypeId , ObjectUtils.recordTypeIdByDevName('Invoice__c','InvoiceNoPo')); 
        }
    }
    
    //when relatedToId = ''
    @IsTest
    public static void  getRecordTypeIdByInvoiceRelatedToIdTest5() {
        //set up test data
        String emptyId = '';
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            String recordTypeId = EM012_Invoice.getRecordTypeIdByInvoiceRelatedToId(emptyId);
            Test.stopTest();	
            //expecting recordtypeID of the record type InvoiceNoPo in Invoices
            System.assertEquals(recordTypeId , ObjectUtils.recordTypeIdByDevName('Invoice__c','InvoiceNoPo')); 
        }
    }
    
    @IsTest
    public static void  attachLinesFromOrderFormTest() {
        //set up test data

        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<InvoiceLine__c> invoiceList = EM012_Invoice.attachLinesFromOrderForm(inv.Id,ord.Id);
            Test.stopTest();	
            //expecting list of one Invoice 
            System.assertEquals(invoiceList.size() , 1); 
        }
    }
    
    @IsTest
    public static void  attachLinesFromContractTest() {
        //set up test data

        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<InvoiceLine__c> invoiceList = EM012_Invoice.attachLinesFromContract(inv.Id,con.Id);
            Test.stopTest();	
            //expecting list of one Invoice 
            System.assertEquals(invoiceList.size() , 1); 
        }
    }
    
    @IsTest
    public static void  getInvoicesofContractTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> invoiceList = EM012_Invoice.getInvoicesofContract(new Set<ID>{con.Id});
            Test.stopTest();
            //expecting list of one contract 
            System.assertEquals(invoiceList.size(), 2); 
        }
    }
    @IsTest
    public static void  getInvoicesofContractNullCaseTest() {
        //set up test data
        System.runAs(testUser) {
            Id conId = [SELECT Id FROM Contract__c LIMIT 1].Id;
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> invoiceList = EM012_Invoice.getInvoicesofContract(null);
            Test.stopTest();
            //expecting list of one contract 
            System.assertEquals(invoiceList, null); 
        }
    }
    @IsTest
    public static void  countContractInvoicesTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            Integer conVersionSize = EM012_Invoice.countContractInvoices(new Set<ID>{con.Id});
            Test.stopTest();
            System.assertEquals(conVersionSize, 2); 
        }
    }
    @IsTest
    public static void  countContractInvoicesNullCaseTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            Integer conVersionSize = EM012_Invoice.countContractInvoices(null);
            Test.stopTest();
            System.assertEquals(conVersionSize, 0); 
        }
    }
    @IsTest
    public static void  attachLinesFromInvoiceTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            List<InvoiceLine__c> invLineList = EM012_Invoice.attachLinesFromInvoice(inv2.id , inv.Id);
            Test.stopTest();
            System.assertEquals(invLineList.size(), 2); 
        }
    }
    //getListWithLinesByFilters
        @IsTest
    public static void  getListWithLinesByFiltersTest() {
        //set up test data
        String filter = 'ID != null';
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> poList = EM012_Invoice.getListWithLinesByFilters(filter);
            Test.stopTest();
            //expecting list of one Invoice fitlered by id != null
            System.assertEquals(poList.size(), 2); 
        }
    }
    @IsTest
    public static void  getTotalAmountTTCTest() {
        //set up test data
        String filter = 'ID != null';
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            Decimal TotalAmountTTC = EM012_Invoice.getTotalAmountTTC(inv.id);
            Test.stopTest();
            //expecting list of one Invoice fitlered by id != null
            System.assertEquals(TotalAmountTTC > 0, true); 
        }
    }
    @IsTest
    public static void  getAssetCodeInvoicedQuantityMapByInvoiceIdsTest() {
        //set up test data
        String filter = 'ID != null';
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            Map<Id , Integer > assetCodeWithInvoicedQuantityMap = EM012_Invoice.getAssetCodeInvoicedQuantityMapByInvoiceIds(new Set<Id>{inv.id});
            Test.stopTest();
            //expecting list of one Invoice fitlered by id != null
            System.assertEquals(assetCodeWithInvoicedQuantityMap != null, true); 
        }
    }
}