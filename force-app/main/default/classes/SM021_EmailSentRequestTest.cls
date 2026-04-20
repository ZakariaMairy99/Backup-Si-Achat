/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class SM021_EmailSentRequestTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

    @testSetup static void setup() {
        System.runAs(testUser) {
        	Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(Pays__c='MA'), 'TestFactoryDefaults.EntityeDefaults',true);
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            Contract__c milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id ,NbrNotifPerDayBeforeContractExp__c=0, 
                                                                                        RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID,ExpirationDate__c=System.Today()),
                                                                                        'TestFactoryDefaults.ContratDefaults',true);
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                                 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Reception__c rec = (Reception__c)TestFactory.createSObject(new Reception__c(Status__c='En cours de validation',ReceptionDate__c=System.Today()-1,
                                                                            purchaseOrder__c = da.Id), 'TestFactoryDefaults.ReceptionDefaults',true);
        }
    }
    
    @IsTest
    public static void  TECH_ContactNotExistTest() {
        System.runAs(testUser){
            Test.startTest();	
                Contact result = SM021_EmailSentRequest.TECH_Contact();
                System.assert(result != null);
            Test.stopTest();
        } 
    } 
    
    @IsTest
    public static void  TECH_ContactAlreadyExistTest() {
        System.runAs(testUser){
            Contact con = new Contact(FirstName='Notification',
                                      LastName='Contact',
                                      Title='Tech Contact Used In Notification Project ');
            insert con;
            Test.startTest();	
                Contact result = SM021_EmailSentRequest.TECH_Contact();
                System.assertEquals(con.Id, result.Id);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  prepareListForNotificationsContractObjTest() {
        //ContractExpiredNotification__c == ExpirationDate__c-NbrNotifPerDayBeforeContractExp__c==TODAY()
        System.runAs(testUser){
            List<Contract__c> con = EM008_Contract.getRecordsByFilter('Id,ContractExpiredNotification__c,BudgetLimitAlertNotification__c ,Country__c'
                                                    ,'LIMIT 1');	
            Test.startTest();
                SM021_EmailSentRequest.prepareListForNotifications(new List<Contract__c>{con.get(0)});
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  prepareListForNotificationsReceptionObjTest() {
        //TECH_ExpiredReception__c == AND (ReceptionDate__c<today(), ISPICKVAL(Status__c, 'En cours de validation'))
        System.runAs(testUser){
            Test.startTest();
                List<Reception__c> recp = EM006_Reception.getRecordsByFilter('Id,Country__c,TECH_ExpiredReception__c','LIMIT 1');
                SM021_EmailSentRequest.prepareListForNotifications(new List<Reception__c>{recp.get(0)});
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  sendEmailRequestTest() {
        System.runAs(testUser){
            List<Contract__c> con = EM008_Contract.getRecordsByFilter('Id,ContractExpiredNotification__c,Country__c','LIMIT 1');
            WR003_EmailSentRequest emailRequest = new WR003_EmailSentRequest();
            emailRequest.recordId = con.get(0).Id;
            emailRequest.typeNotification = con.get(0).ContractExpiredNotification__c;
            emailRequest.countryCode=con.get(0).Country__c;
        	Test.startTest();
                SM021_EmailSentRequest.sendEmailRequest(new List<WR003_EmailSentRequest>{emailRequest});
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  sendListEmailRequestTest() {
        System.runAs(testUser){
            List<Contract__c> con = EM008_Contract.getRecordsByFilter('Id,ContractExpiredNotification__c,Country__c,NomFournisseur__c,Entity__c,RecordTypeId','LIMIT 1');
            
            Contract__c con1 = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = con.get(0).NomFournisseur__c, Entity__c = con.get(0).Entity__c ,NbrNotifPerDayBeforeContractExp__c=0, 
                                                                        RecordTypeId =con.get(0).RecordTypeId,ExpirationDate__c=System.Today()),
                                                                        'TestFactoryDefaults.ContratDefaults',true);
            WR003_EmailSentRequest emailRequest = new WR003_EmailSentRequest();
            emailRequest.recordId = con.get(0).Id;
            emailRequest.typeNotification = con.get(0).ContractExpiredNotification__c;
            emailRequest.countryCode=con.get(0).Country__c;

            WR003_EmailSentRequest emailRequest1 = new WR003_EmailSentRequest();
            emailRequest1.recordId = con1.Id;
            emailRequest1.typeNotification = con1.ContractExpiredNotification__c;
            emailRequest1.countryCode=con1.Country__c;

            List<WR003_EmailSentRequest> emailReqList = new List<WR003_EmailSentRequest>{emailRequest,emailRequest1};
        	Test.startTest();
                SM021_EmailSentRequest.sendEmailRequest(emailReqList);
            Test.stopTest();
        } 
    }
}