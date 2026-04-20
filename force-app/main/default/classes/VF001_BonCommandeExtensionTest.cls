/**
* @author D&A TECHNOLOGIES
* @date Création  
* @description  ObjectUtils test class
*/
@isTest
public class VF001_BonCommandeExtensionTest {

    static User testUser;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
   
        @IsTest
    public static  void getPurshasingLinesTest(){
        
        System.runAs(testUser){
             Account acc = (Account)TestFactory.createSObject(new Account(Name = 'FOURNISSEUR CAISSE Assurances Maroc'), 'TestFactoryDefaults.AccountDefaults',true);
            
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            
            
            Contract__c decompte = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , Description__c='DecompteTest',
                                                                                          RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM008_Contract.SOBJECT_API_NAME ,  EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)), 
                                                                          'TestFactoryDefaults.ContratDefaults',true);
            
            Invoice__c inv2 =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.CAISSE_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                    Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION  , Contract__c = decompte.Id , PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME ,  'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            OrderForm__c orderForm = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 'TestFactoryDefaults.OrderFormDefaults',true); 
           
             PageReference testPage = Page.VF001_BonCommande; 
             Test.setCurrentPage(testPage);
             testPage.getParameters().put('Id', String.valueOf(orderForm.Id));
       
              ApexPages.StandardController sc = new  ApexPages.StandardController(orderForm);     
              VF001_BonCommandeExtension ext = new VF001_BonCommandeExtension(sc);         
        
              System.debug(ext.getPurshasingLines()); 
              //List<Account> al = [Select Name from Account where Name LIKE '%Test%' LIMIT 1];
            // System.assertEquals(1, al.size());            
        }
    }
   
      
}