/**
 * @author D&A TECHNOLOGIES
 * @date Création 

 * @description
 */
@isTest
public with sharing class GetInvoicesU3RestTest {
    static User testUser;
    static VATCode__c tva;
    static Entity__c ent;

    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;

        System.runAs(testUser) {
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(Pays__c='MA',EntityCode__c='MA01'), 'TestFactoryDefaults.EntityeDefaults',true);
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
        }    
    }

    public static void createRestContextRequest (WR004_RequestU3Wrapper reqPost){
        RestRequest request = new RestRequest();
        request.requestUri = '/services/apexrest/invoices';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueof( JSON.serialize(reqPost) );
        RestContext.request = request;
    }
    
    @IsTest
    public static void  GetInvoicesU3RestTest() {
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(Entity__c=ent.Id,Status__c=EM012_Invoice.STATUS_EN_COURS_CREATION,
                        Supplier__c=acc.Id,recordTypeId=EM012_Invoice.RT_InvoiceNoPo,SupplierInvoiceNumber__c='123456'),'TestFactoryDefaults.InvoiceDefaults',true);
            InvoiceLine__c invLine = (InvoiceLine__c)TestFactory.createSObject(new InvoiceLine__c(RecordTypeId=EM016_InvoiceLine.RT_LINE_NO_PO_TYPE,
                                                        Invoice__c = inv.Id,Entity__c=ent.Id,TVACode__c= tva.Id),
                                                        'TestFactoryDefaults.InvoiceLineDefaults',true);
            inv.Status__c = EM012_Invoice.STATUS_VALIDEE;
            ObjectUtils.updateByPassingValidation(inv);

            WR004_RequestU3Wrapper reqPost= new WR004_RequestU3Wrapper();
            DateTime d = datetime.now();
            reqPost.fromDate = d.format('yyyy-MM-dd HH:mm:ss');
            createRestContextRequest(reqPost);
	    	Test.startTest();
                WR005_ResponseU3Wrapper rep = GetInvoicesU3Rest.getFiltredInvoices();
                System.assert(rep.Errors == null);
            Test.stopTest();
        }
    }

    @IsTest
    public static void  GetInvoicesU3RestErrorCaseTest() {
        System.runAs(testUser) {
            WR004_RequestU3Wrapper reqPost= new WR004_RequestU3Wrapper();
            reqPost.fromDate = null;
            createRestContextRequest(reqPost);
	    	Test.startTest();
                WR005_ResponseU3Wrapper rep = GetInvoicesU3Rest.getFiltredInvoices();
                System.assert(rep.Errors.get(0).codeError == '0001');
            Test.stopTest();
        }
    }

    @IsTest
    public static void  GetInvoicesU3RestNoDataFoundedTest() {
        System.runAs(testUser) {
            WR004_RequestU3Wrapper reqPost= new WR004_RequestU3Wrapper();
            DateTime d = datetime.now();
            reqPost.fromDate = d.format('yyyy-MM-dd HH:mm:ss');
            createRestContextRequest(reqPost);
	    	Test.startTest();
                WR005_ResponseU3Wrapper rep = GetInvoicesU3Rest.getFiltredInvoices();
                System.assert(rep.FH.countOfDocumentHeaders == '0');
            Test.stopTest();
        }
    }
    
   @IsTest
    public static void  checkRequestTest() {
        System.runAs(testUser) {
            WR004_RequestU3Wrapper reqPost = new WR004_RequestU3Wrapper();
            DateTime d = datetime.now();
            reqPost.fromDate = d.format('yyyy-MM-dd HH:mm:ss');
            //case1: pas d'erreur
            List<WR005_ResponseU3Wrapper.Error> err = GetInvoicesU3Rest.checkRequest(reqPost);
            System.assert(err.size() == 0);

            //case2 : Error Code : 0001 fromDate == null
            reqPost.fromDate = null;
            List<WR005_ResponseU3Wrapper.Error> err1 = GetInvoicesU3Rest.checkRequest(reqPost);
            System.assert(err1.get(0).codeError == '0001');

            //case3 : Error Code : 0002 invalide date
            reqPost.fromDate = 'INVALIDE DATE';
            List<WR005_ResponseU3Wrapper.Error> err2 = GetInvoicesU3Rest.checkRequest(reqPost);
            System.assert(err2.get(0).codeError == '0002');
        }
    }

    @IsTest
    public static void  dateToU3DateFormatTest(){
        System.runAs(testUser) {
            Date input = System.today();
            String u3DateFormat = GetInvoicesU3Rest.dateToU3DateFormat(input);
            System.assert(u3DateFormat != null);
        }
    }

    @IsTest
    public static void  dateToU3DateFormatNullCaseTest(){
        System.runAs(testUser) {
            String u3DateFormat = GetInvoicesU3Rest.dateToU3DateFormat(null);
            System.assert(u3DateFormat == null);
        }
    }

    @IsTest
    public static void  getMappingDHTest(){
        System.runAs(testUser) {
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(Entity__c=ent.Id,Status__c=EM012_Invoice.STATUS_VALIDEE , 
                                                         recordTypeId = EM012_Invoice.RT_InvoiceNoPo,SupplierInvoiceNumber__c='123456'),
                                                         'TestFactoryDefaults.InvoiceDefaults',true);
            List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters('Id = \''+ inv.Id + '\'');
            WR005_ResponseU3Wrapper.DH_Wrapper dhWrapper = GetInvoicesU3Rest.getMappingDH(lstInvoices.get(0));
            System.assert(dhWrapper != null);
        }
    }

    @IsTest
    public static void  getMappingDLHeaderK2Test(){//PassengerSupplier
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Country__c='MA',recordTypeId=EM001_Account.RT_PassengerSupplier),
                                                                     'TestFactoryDefaults.AccountDefaults',true);
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(Supplier__c=acc.Id ,Status__c=EM012_Invoice.STATUS_VALIDEE , 
                                                         recordTypeId=EM012_Invoice.RT_InvoiceNoPo,SupplierInvoiceNumber__c='123456'),
                                                         'TestFactoryDefaults.InvoiceDefaults',true);
            List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters('Id = \''+ inv.Id + '\'');
            WR005_ResponseU3Wrapper.DL_Wrapper dlWrapper = GetInvoicesU3Rest.getMappingDLHeader(1,lstInvoices.get(0));
            System.assert(dlWrapper.dataGroupIndicator == 'K2');
        }
    }

    @IsTest
    public static void  getMappingDLHeaderK1Test(){//TechnicalSupplier
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Country__c='MA',recordTypeId=EM001_Account.RT_TechnicalSupplier),
                                                                     'TestFactoryDefaults.AccountDefaults',true);
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(Supplier__c=acc.Id ,Status__c=EM012_Invoice.STATUS_VALIDEE , 
                                                         recordTypeId=EM012_Invoice.RT_InvoiceNoPo,SupplierInvoiceNumber__c='123456'),
                                                         'TestFactoryDefaults.InvoiceDefaults',true);
            List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters('Id = \''+ inv.Id + '\'');
            WR005_ResponseU3Wrapper.DL_Wrapper dlWrapper = GetInvoicesU3Rest.getMappingDLHeader(1,lstInvoices.get(0));
            System.assert(dlWrapper.dataGroupIndicator == 'K1');
        }
    }

    @IsTest
    public static void  getMappingDLsGrp_S_Test(){
        System.runAs(testUser) {
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c=ent.Id), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(Status__c=EM012_Invoice.STATUS_EN_COURS_CREATION,SupplierInvoiceNumber__c='123456' , 
                                                        recordTypeId=EM012_Invoice.RT_InvoiceNoPo),'TestFactoryDefaults.InvoiceDefaults',true);
            InvoiceLine__c invLine = (InvoiceLine__c)TestFactory.createSObject(new InvoiceLine__c(RecordTypeId=EM016_InvoiceLine.RT_LINE_NO_PO_TYPE,Invoice__c = inv.Id,
                                                        Entity__c=ent.Id,PurchaseFamilyCode__c = pfc.Id,TVACode__c= tva.Id),
                                                         'TestFactoryDefaults.InvoiceLineDefaults',true);
   	
            List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters('Id = \''+ inv.Id + '\'');
            if(lstInvoices.get(0).InvoiceLines__r != null && lstInvoices.get(0).InvoiceLines__r.size()>0){
                WR005_ResponseU3Wrapper.DL_Wrapper dlWrapper = GetInvoicesU3Rest.getMappingDLs(1,lstInvoices.get(0),lstInvoices.get(0).InvoiceLines__r.get(0));
                System.assert(dlWrapper.dataGroupIndicator == 'S');
            }else {
                //error dans l'insertion de ligne de facture
                System.assert(false);
            }
        }
    }

    @IsTest
    public static void  getMappingDLsGrp_A_Test(){
        System.runAs(testUser) { 
            AssetCode__c asset=(AssetCode__c)TestFactory.createSObject(new AssetCode__c( Name ='Test' , statut__c = EM030_AssetCode.STATUS_EN_COURS), 'TestFactoryDefaults.AssetCodeDefaults', true);
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(Status__c=EM012_Invoice.STATUS_EN_COURS_CREATION ,SupplierInvoiceNumber__c='123456', 
                                                        recordTypeId=EM012_Invoice.RT_InvoiceNoPo),'TestFactoryDefaults.InvoiceDefaults',true);
            InvoiceLine__c invLine = (InvoiceLine__c)TestFactory.createSObject(new InvoiceLine__c(RecordTypeId=EM016_InvoiceLine.RT_LINE_NO_PO_TYPE,Invoice__c=inv.Id,
                                                        Entity__c=ent.Id,AssetCode__c=asset.Id,TVACode__c= tva.Id),
                                                        'TestFactoryDefaults.InvoiceLineDefaults',true);
        
            List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters('Id = \''+ inv.Id + '\'');
            if(lstInvoices.get(0).InvoiceLines__r != null && lstInvoices.get(0).InvoiceLines__r.size()>0){
                WR005_ResponseU3Wrapper.DL_Wrapper dlWrapper = GetInvoicesU3Rest.getMappingDLs(1,lstInvoices.get(0),lstInvoices.get(0).InvoiceLines__r.get(0));
                System.assert(dlWrapper.dataGroupIndicator == 'A');
            }else {
                //error dans l'insertion de ligne de facture
                System.assert(false);
            }
        }
    }
}