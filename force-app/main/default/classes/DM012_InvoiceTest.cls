/**
* @author D&A TECHNOLOGIES
* @date Création 
* @updated by D&A TECHNOLOGIES
* @description DM012_Invoic Test  class
*/
@isTest
public class DM012_InvoiceTest {
    
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static Account acc ;
    static Entity__c ent ;
    static Contract__c con ;
    static Invoice__c invoice ;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            //insert Invoice
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id), 'TestFactoryDefaults.ContratDefaults',true);
            
            invoice =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                            Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id), 'TestFactoryDefaults.InvoiceDefaults',true);
        }
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> poList = DM012_Invoice.getListByIds(new Set<ID>{invoice.Id});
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
            List<Invoice__c> poList = DM012_Invoice.getListByIdsByFilter(new Set<ID>{invoice.Id}, filter);
            Test.stopTest();
            //expecting list of one Invoice 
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
            List<Invoice__c> poList = DM012_Invoice.getAllByFilter(filter);
            Test.stopTest();
            //expecting list of one Invoice 
            System.assertEquals(poList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListWithInvoiceLinesByIdsTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            List<Invoice__c> invoiceList = DM012_Invoice.getListWithInvoiceLinesByIds(new Set<ID>{invoice.Id});
            Test.stopTest();
            //expecting list of one Invoice 
            System.assertEquals(invoiceList.size(), 1); 
        }
    }
        
    @IsTest
    public static void   countContractInvoicesTest(){
        System.runAs(testUser) {
            invoice.Contract__c=con.Id;
            ObjectUtils.updateByPassingValidation(invoice);
            //test getListByPoIdsTest as an administrator user 
            Test.startTest();
            Integer  invoiceSize=DM012_Invoice.countContractInvoices(new Set<Id>{con.Id});            
            Test.stopTest();
            //expecting list of one Invoice 
            System.assertEquals(invoiceSize,1); 
        }
        
        
    }
}