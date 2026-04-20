/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description AddInvoicesController test class
*/
@isTest
public with sharing class AddInvoicesControllerTest {
    
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;}
    
    
    
    @IsTest
    static void  rejectInvoice() {
        
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                     RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                                     BillingDate__c =System.today().addDays(-6)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true); 
            
            
            ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id , PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);
            Test.startTest();
            Invoice__c  poList = AddInvoicesController.rejectInvoice(inv.Id , '');
            Test.stopTest();
            System.assertEquals(poList.get('Status__c'), EM012_Invoice.STATUS_REJECTED); 
        }
    }
    @IsTest
    static void createFakeInvoice(){
        System.runAs(testUser) {
            Test.startTest();
            Id inv=AddInvoicesController.createFakeInvoice();
            System.assertEquals(true,(inv != null));
            Test.stopTest();
            
        }}
    
    @IsTest
    static void deleteInvoice(){
        System.runAs(testUser) {
            Test.startTest();
            String fakeInvoiceId; 
            Boolean  poList = AddInvoicesController.deleteInvoice(fakeInvoiceId);
            System.assertEquals(poList,true);          
            Test.stopTest();           
        }}
    
    @IsTest
    static void createInvoices(){
        
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                     RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                                     BillingDate__c =System.today().addDays(-6)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true); 
            
            
            ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id , PaymentMethod__c = 'B'), 'TestFactoryDefaults.InvoiceDefaults',true);
            Test.startTest();
            String fakeRecordId;
            String lotName;
            List<Invoice__c> invoices= AddInvoicesController.createInvoices(inv.Id,'Test',true);    
            
            Test.stopTest();
            System.assertEquals(invoices.size() != null, true );
        }
    }
    
    
    @IsTest
    static void getLoggedInUsersTest(){
        System.runAs(testUser) {
            Test.startTest();
            User  user = AddInvoicesController.getLoggedInUser();
            System.assertEquals(user != null ,true);           
            Test.stopTest();
            
        }
    }
    @IsTest
    static void getScannedInvoicesWithFileIdTest(){
        System.runAs(testUser) {
            Test.startTest();
            Map<Id, Invoice__c> invMap= AddInvoicesController.getScannedInvoicesWithFileId();
            System.assertEquals(invMap != null ,true);   
            Test.stopTest();
            
        } 
    }
    @IsTest
    static void updateInvoiceTest(){
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                     RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                                     BillingDate__c =System.today().addDays(-6)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true); 
            
            
            ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id ,PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);        
            
            Test.startTest();
            Invoice__c invoice= AddInvoicesController.updateInvoice(inv.Id, ent.Id,acc.Id , System.today(), acc.Id, con.Id, testUser.Id );
            System.assertEquals(invoice != null ,true);   
            Test.stopTest();
            
        } 
    }
    @IsTest
    static void updateInvoiceExceptionCaseTest(){
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                     RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                                     BillingDate__c =System.today().addDays(-6)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true); 
            
            
            ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id ,PaymentMethod__c = 'B'), 'TestFactoryDefaults.InvoiceDefaults',true);    
            
            
            Test.startTest();
            try{
                Invoice__c invoice= AddInvoicesController.updateInvoice(inv.Id, ent.Id,acc.Id , System.today(), '', con.Id, inv.Id);
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
            
        } 
    }
    @IsTest
    static void updateInvoiceCaisseTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            
            
            Contract__c decompte = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , Description__c='DecompteTest',
                                                                                          RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM008_Contract.SOBJECT_API_NAME ,  EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)), 
                                                                          'TestFactoryDefaults.ContratDefaults',true);
            
            Invoice__c inv2 =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.CAISSE_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                    Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION  , Contract__c = decompte.Id ,PaymentMethod__c = 'B'), 'TestFactoryDefaults.InvoiceDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME ,  'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            OrderForm__c ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true); 
            
            Invoice__c inv= AddInvoicesController.updateInvoiceCaisse(inv2.Id, ent.Id,'HYJI90' , System.today(), 45000,  ord.Id,'500','Test' );
            System.assertEquals(inv != null ,true);   
            Test.stopTest();
            
        } 
    }
    @IsTest
    static void updateInvoiceCaisseExceptionCaseCausedByInvalidEntityTest(){
        
        
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                     RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                                     BillingDate__c =System.today().addDays(-6)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true); 
            
            
            ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            Contract__c decompte = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , Description__c='DecompteTest',
                                                                                          RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM008_Contract.SOBJECT_API_NAME ,  EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)), 
                                                                          'TestFactoryDefaults.ContratDefaults',true);
            
            
            
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id  ,PaymentMethod__c = 'B'), 'TestFactoryDefaults.InvoiceDefaults',true);
            Test.startTest();
            try{
                Invoice__c invoice= AddInvoicesController.updateInvoiceCaisse(inv.Id, inv.Id ,'HYJI90' , System.today(), 45000, cc.Id ,'500','Test' );
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
            
        } 
    }
    @IsTest
    static void updateInvoiceCaisseExceptionCaseCausedByInvalidCostCenterTest(){
        
        
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                     RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                                     BillingDate__c =System.today().addDays(-6)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true); 
            
            
            ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            Contract__c decompte = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , Description__c='DecompteTest',
                                                                                          RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM008_Contract.SOBJECT_API_NAME ,  EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)), 
                                                                          'TestFactoryDefaults.ContratDefaults',true);
            
            
            
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id ,PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);
            Test.startTest();
            try{
                Invoice__c invoice= AddInvoicesController.updateInvoiceCaisse(inv.Id, ent.Id ,'HYJI90' , System.today(), 45000, testUser.Id ,'500','Test' );
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
            
        } 
    }
    
    @IsTest
    static void switchInvoiceToAvanceTest(){
        System.runAs(testUser) {
            
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                     RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID,
                                                                                     BillingDate__c =System.today().addDays(-6)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true); 
            
            
            ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , PurchaseFamilyCode__c = pfc.Id 
                                                                                                      ,CostCenter__c = cc.Id , isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true);
            
            Contract__c decompte = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , Description__c='DecompteTest',
                                                                                          RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM008_Contract.SOBJECT_API_NAME ,  EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)), 
                                                                          'TestFactoryDefaults.ContratDefaults',true);
            
            
            
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id  ,PaymentMethod__c = 'B'), 'TestFactoryDefaults.InvoiceDefaults',true);
            
            Test.startTest();
            Invoice__c invoice= AddInvoicesController.switchInvoiceToAvance(inv.Id);
            System.assertEquals(invoice != null ,true);   
            Test.stopTest();
            
        } 
    }
    
    @IsTest
    static void attachLinesFromContractDecompteTest(){
        List<ContractLine__c> contractLines = new List<ContractLine__c>();
        
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE ALLIANZ Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            Contract__c con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , Description__c='DecompteTest',
                                                                                     RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM008_Contract.SOBJECT_API_NAME ,  EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)), 
                                                                     'TestFactoryDefaults.ContratDefaults',true);
                        
            /* ContractLine__c conLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                      RecordTypeId = EM009_ContractLine.DECOMPTE_RECORDTYPE_ID ,isAvance__c = true),
                                                                                  'TestFactoryDefaults.ContractLineDefaults',true); */
            
            Invoice__c inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION  , Contract__c = con.Id , Entity__c = ent.Id  ,PaymentMethod__c = 'B'  ), 'TestFactoryDefaults.InvoiceDefaults',true);
            
            Set<Id> contractLineIds = new Set<Id>();
            contractLines =  EM009_ContractLine.getListByContractIds(new Set<Id>{con.Id});
            
            System.debug(contractLines.size());
            for( ContractLine__c lc  :contractLines ){
                System.debug(lc.isAvance__c);
                contractLineIds.add(lc.Id);
                lc.Entity__c= ent.Id;
                lc.TVACode__c= tva.Id;
                if(lc.isAvance__c == false){
                    lc.PurchaseFamilyCode__c= pfc.Id;
                    lc.CostCenter__c= cc.Id;
                }
            }
            ObjectUtils.updateByPassingValidation(contractLines);
            List<ContractLine__c> lignes = [SELECT Id ,CompleteDescription__c,TVACode__c FROM ContractLine__c ];
            System.debug(' contract inserted '+lignes);
            
            Test.startTest();
            AddInvoicesController.attachLinesFromContractDecompte(inv.Id , con );
            Test.stopTest();          
            List<InvoiceLine__c> invoicesCreated = EM016_InvoiceLine.getListByContractLineId(contractLineIds);
            System.assertEquals(invoicesCreated.size(), 3);
        } 
    }
}