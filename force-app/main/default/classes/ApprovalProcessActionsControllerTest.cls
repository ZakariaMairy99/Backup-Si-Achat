/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description ApprovalProcessActionsController test class
*/
@isTest
public class ApprovalProcessActionsControllerTest {
    static User testUser , user2 , user3 , user4  , firstUser;
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static Id AvecCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Avec_Catalogue');

    static Id profId;
    static Account acc ;
    static Entity__c ent ;
    static CostCenter__c cc ;
    static PurchaseFamilyCode__c pfc ;
    static ApprovalMatrixParameter__c conAppMatx , conAppMatx2 , conAppMatx3 , conAppMatx4 , accountAppMatx , accountappMatx2 , accountAppMatx3 ,accountAppMatx4 ;
    static VATCode__c tva ;
    static Contract__c con ;
    static ContractLine__c lc ;
    static Group gr ;
    static GroupMember gm ; 
    static  PurchaseOrder__c da ;
    static OrderForm__c ord ;   
    static PurchasingLine__c pl ;
    static  Reception__c rec ;
    static Invoice__c inv ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        profId =TestFactoryDefaults.getProfileAdminId();
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) { 
            user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'ZOUAQ', FirstName ='Laila'), 'TestFactoryDefaults.UserDefaults', true);
            
            user3 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'ELQOUSSI', FirstName ='Doha'  ), 'TestFactoryDefaults.UserDefaults', true);
            
            user4 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'AMFALISS', FirstName ='FZ'), 'TestFactoryDefaults.UserDefaults', true);
            
            
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults', true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults', true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults', true);
            
            pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id  , PurchaseFamilyCode__c ='610403201'), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults', true);
            
            conAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Contract__c',Country__c = 'MA' , Approval__c=user2.Id , MinAmount__c=1,
                                                                                                                CostCenterCode__c=cc.CostCenterCode__c ,PurchaseFamilyCode__c = pfc.PurchaseFamilyCode__c, Role__c ='Propriétaire du budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true);
            
            conAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Contract__c',Country__c = 'MA', Approval__c=user3.Id, MinAmount__c=1,
                                                                                                                 CostCenterCode__c=cc.CostCenterCode__c ,PurchaseFamilyCode__c = pfc.PurchaseFamilyCode__c, Role__c ='Trésorier'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true);  
            
            conAppMatx3 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Contract__c',Country__c = 'MA' , Approval__c=user4.Id, MinAmount__c=1,
                                                                                                                 CostCenterCode__c=cc.CostCenterCode__c ,PurchaseFamilyCode__c = pfc.PurchaseFamilyCode__c, Role__c ='Achat'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true); 
            
            conAppMatx4 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Contract__c',Country__c = 'MA' , Approval__c=testUser.Id, MinAmount__c=1,
                                                                                                                 CostCenterCode__c=cc.CostCenterCode__c ,PurchaseFamilyCode__c = pfc.PurchaseFamilyCode__c,  Role__c ='Propriétaire du budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true);
            
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults', true);
            
            
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                         RecordTypeId =EM008_Contract.PRICINGCONDITIONS_RECORDTYPE_ID ),'TestFactoryDefaults.ContratDefaults', true);
            
            lc =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = con.Id ,Entity__c = ent.Id , TVACode__c = tva.Id, PurchaseFamilyCode__c=pfc.Id ,
                                                                                 RecordTypeId =  EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID , CostCenter__c = cc.Id ),
                                                             'TestFactoryDefaults.ContractLineDefaults', true); 
            
            gr = (Group)TestFactory.createSObject(new Group(Name='group1'), 'TestFactoryDefaults.GroupDefaults', true);
            
            firstUser = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true), 'TestFactoryDefaults.UserDefaults', true);
            
            gm = (GroupMember)TestFactory.createSObject(new GroupMember(UserOrGroupId = firstUser.Id , GroupId = gr.Id), 'TestFactoryDefaults.GroupMemberDefaults', true);
            
            // Account Approval matrix params
            accountAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , Approval__c=user2.Id ,
                                                                                                                    IsObservator__c=true,	DelegatedUser__c=user2.Id,Role__c ='Achat' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true);
            
            
            accountappMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA', Group__c=gr.Id,
                                                                                                                     IsObservator__c=true , Role__c ='PDG' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true);  
            
            accountAppMatx3 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , Approval__c=user4.Id,
                                                                                                                     DelegatedUser__c=testUser.Id, Role__c ='Propriétaire du budget' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true); 
            
            accountAppMatx4 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , Approval__c=testUser.Id,
                                                                                                                     IsObservator__c=true , Role__c ='DAF' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults', true); 
            
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
           
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id ), 
                                                                       'TestFactoryDefaults.OrderFormDefaults',true);
            
            pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id , AccountAssignement__c = 'A (Asset)' ),
                                                                                 'TestFactoryDefaults.PurchasingLineDefaults',true); 
           	rec = (Reception__c)TestFactory.createSObject(new Reception__c(CurrencyIsoCode='MAD',purchaseOrder__c = da.Id, OrderForm__c = ord.Id , Status__c = EM006_Reception.STATUS_BEING_VALIDATED), 
                                                                       'TestFactoryDefaults.ReceptionDefaults',true);
            
            inv =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME),
                                                                                   Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , Contract__c = con.Id , PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);    
        }
    } 
    
    @IsTest
    public static void  getSObjectAPINameFromIdTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            String sObjName = ApprovalProcessActionsController.getSObjectAPINameFromId(acc.Id);
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(sObjName != '', true); 
        }
    }
    @IsTest
    public static void  getApprovalStepsJsonTest() {
        //set up test data
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            ApprovalProcessActionsController.submitProcessAction(con.Id, 'submitting');
            WR001_GetApprovalMatrix approvalSteps = ApprovalProcessActionsController.getApprovalStepsJson(con.Id);
            Test.stopTest();
            System.assertEquals(approvalSteps != null, true); 
        }
    }
    @IsTest
    public static void  approvProcessActionContractCaseTest() {
        //set up test data
        System.runAs(testUser) {
            ApprovalProcessActionsController.submitProcessAction(con.Id, 'submitting');
            System.debug(' TECH_ApprovalProcessSteps__c '+con.TECH_ApprovalProcessSteps__c);
            Test.startTest();
            try{
                ApprovalProcessActionsController.approvProcessAction(con.Id, ' commentaire ',true);
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
        }
    }
    @IsTest
    public static void  approvProcessActionAccountCaseTest() {
        //set up test data
        System.runAs(testUser) {
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            System.debug(' TECH_ApprovalProcessSteps__c '+acc.TECH_ApprovalProcessSteps__c);
            Test.startTest();
            ApprovalProcessActionsController.approvProcessAction(acc.Id, ' commentaire ',true);
            Test.stopTest();
        }
    }
    @IsTest
    public static void  approvProcessActionAccountRejectCaseTest() {
        //set up test data
        System.runAs(testUser) {
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            System.debug(' TECH_ApprovalProcessSteps__c '+acc.TECH_ApprovalProcessSteps__c);
            Test.startTest();
            ApprovalProcessActionsController.approvProcessAction(acc.Id, ' commentaire ',false);
            Test.stopTest();
        }
    }
    @IsTest
    public static void  validateApprovalActionTest() {
        
        System.runAs(user2) {
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            Test.startTest();
            String result=ApprovalProcessActionsController.validateApprovalAction(acc.Id);
            Test.stopTest();
            System.assertEquals(result, Label.ApprovalProcessActionsController_YouAreNotCurrentApprover);
        }
    }
    @IsTest
    public static void  submitProcessActionExceptionCaseTest() {
        //set up test data
        
        System.runAs(testUser) {
            Test.startTest();
            try{
                ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void  addApproverTest() {
        //set up test data
        
        System.runAs(testUser) {
            Test.startTest();
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            ApprovalProcessActionsController.addApprover(acc.Id, null, null, user2.Id, 'Aniss Mbarki', null, 1, true, false, 'test');
            Test.stopTest();
        }
    }
    @IsTest
    public static void  addApproverBeforeTest() {
        
        System.runAs(testUser) {
            Test.startTest();
            ApprovalProcessService.setDefaultApprovalProcessSteps(acc.Id);
            ApprovalProcessActionsController.addApprover(acc.Id, null, null, user2.Id, 'Aniss Mbarki', null, 1, true, true, 'test');
            Test.stopTest();
        }
    }
    @IsTest
    public static void  deleteApproverTest() {
        
        
        System.runAs(testUser) {
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            ApprovalProcessActionsController.addApprover(acc.Id, null, null, user2.Id, 'Aniss Mbarki', null, 1, true, false, 'test');
            Test.startTest();
            //public static String deleteApprover(Id recordId,integer stepOrder, String groupOrUserName, String comment)
            ApprovalProcessActionsController.deleteApprover(acc.Id, 1, 'Aniss Mbarki', 'delete a user');
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void  deleteApproverExceptionCaseTest() {
        
        System.runAs(testUser) {
            Test.startTest();
            try{
                ApprovalProcessActionsController.deleteApprover(null ,  0, '', 'delete a user');
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
        }
    }
    @IsTest
    public static void  validateobjectApprovalActionTest() {
        
        System.runAs(testUser) {
            Test.startTest();
            Boolean res = ApprovalProcessActionsController.validateobjectApprovalAction(con.Id);
            Test.stopTest();
            System.assert(res, true);
        }
    }
    @IsTest
    public static void  validateobjectApprovalActionExceptionCaseTest() {
        
        
        System.runAs(testUser) {
            Test.startTest();
            try{
                Boolean res = ApprovalProcessActionsController.validateobjectApprovalAction(testUser.Id);
            }
            catch (AuraHandledException ex)
            {
                System.assertEquals(ex.getMessage(), 'Script-thrown exception');
            }
            Test.stopTest();
        }
    }
    @IsTest
    public static void validateInitApprovalActionTest(){
        
        System.runAs(testUser) {
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            acc.Status__c = EM001_Account.STATUS_BEING_CREATED;
            ObjectUtils.updateByPassingValidation(acc);
            Test.startTest();
            String res = ApprovalProcessActionsController.validateInitApprovalAction(acc.Id);
            Test.stopTest();
            System.assertEquals(res, null);
        }   
    }
    @IsTest
    public static void validateInitApprovalActionWithValideStatusTest(){
        
        System.runAs(testUser) {
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submitting');
            Test.startTest();
            String res = ApprovalProcessActionsController.validateInitApprovalAction(acc.Id);
            Test.stopTest();
            System.assertEquals(res,Label.ApprovalProcessActionsController_RecordMustBeInCreationToSubmitIt );
        }   
    }
    @IsTest
    public static void getNumberOfFilesByRecordIdWithNoDocumentTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            Integer res = ApprovalProcessActionsController.getNumberOfFilesByRecordId(acc.Id);
            Test.stopTest();
            System.assertEquals(res,0 );
        }   
    }
    @IsTest
    public static void getNumberOfFilesByRecordIdTest(){
        
        System.runAs(testUser) {
            //Create Document
            ContentVersion contVer = new ContentVersion(Title='Test file' , PathOnClient ='Doc.pdf' ,VersionData = Blob.valueOf('Test Content'),IsMajorVersion = true);
            Insert contVer;
            //Get Content Documents
            Id conDocId = DM022_ContentDocument.getListContentVersionByIds(new Set<Id>{contVer.Id})[0].ContentDocumentId;   
            //Create ContentDocumentLink 
            ContentDocumentLink cdl = New ContentDocumentLink(LinkedEntityId = acc.Id ,ContentDocumentId =conDocId , shareType='V'  );
            Insert cdl;
            Test.startTest();
            Integer res = ApprovalProcessActionsController.getNumberOfFilesByRecordId(acc.Id);
            Test.stopTest();
            System.assertEquals(res,1);
        }   
    }
    
    @IsTest
    public static void checkLineAssetOrChargeTypeTest(){
        
        System.runAs(testUser) {
            
            Test.startTest();
            Boolean res = ApprovalProcessActionsController.checkLineAssetOrChargeType(da.Id);
            Test.stopTest();
            System.assertEquals(res, true);
            
        }   
    }
    
    @IsTest
    public static void checkRequiredFieldsTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            String msg = ApprovalProcessActionsController.checkRequiredFields(acc.Id);
            Test.stopTest();
            System.assertEquals(msg, '');
            
        }   
    }
    
    @IsTest
    public static void CheckFilesByRecordIdTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            String res = ApprovalProcessActionsController.CheckFilesByRecordId(da.Id);
            Test.stopTest();
            System.assertEquals(res, 'Il faut avoir au moins un devis attaché à cette demande d\'achat avant de soumettre pour approbation !');
            
        }   
    }
    
    @IsTest
    public static void getToTalAmountOfTTCPurchaseOrderCaseTest(){
        
        System.runAs(testUser) {
            Test.startTest();
            Decimal totalTTc = ApprovalProcessActionsController.getToTalAmountOfTTC(da.Id);
            Test.stopTest();
            System.assertEquals(totalTTc, 0);
            
        }   
    }
    @IsTest
    public static void getToTalAmountOfTTCContractCaseTest(){
        
        System.runAs(testUser) {
            
            Test.startTest();
            Decimal totalTTc = ApprovalProcessActionsController.getToTalAmountOfTTC(con.Id);
            Test.stopTest();
            System.assertEquals(totalTTc, 1100);
            
        }   
    }
    @IsTest
    public static void getToTalAmountOfTTCReceptionCaseTest(){
        
        System.runAs(testUser) {

            Test.startTest();
            Decimal totalTTc = ApprovalProcessActionsController.getToTalAmountOfTTC(rec.Id);
            Test.stopTest();
            System.assertEquals(totalTTc, 0);
            
        }   
    }
    @IsTest
    public static void getToTalAmountOfTTCInvoiceCaseTest(){
        
        System.runAs(testUser) {

            Test.startTest();
            Decimal totalTTc = ApprovalProcessActionsController.getToTalAmountOfTTC(inv.Id);
            Test.stopTest();
            System.assertEquals(totalTTc, 0);
            
        }   
    }
    @IsTest
    public static void getPurchaseOrderRecordTypeByIdTest(){
        
        System.runAs(testUser) {

            Test.startTest();
            PurchaseOrder__c recordType = ApprovalProcessActionsController.getPurchaseOrderRecordTypeById(da.Id);
            Test.stopTest();
            System.assertEquals(recordType != null , true);
            
        }   
    }

    @IsTest
    public static void CheckFilesByRecordIdWithJustificatifDerogationFileTest(){
        
        System.runAs(testUser) {
                        
            PurchaseOrder__c da1 = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( RecordTypeId = AvecCatalogue_RECORDTYPEID , Entity__c = ent.Id, Bypass__c = true), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Test.startTest();
            String res = ApprovalProcessActionsController.CheckFilesByRecordId(da1.Id);
            Test.stopTest();
            System.assertEquals(res , 'Il faut avoir au moins une justification de dérogation attaché à cette demande d\'achat avant de soumettre pour approbation !');
            
        }   
    }
    @IsTest
    public static void sendNotifMailToGrpMembersTest(){
        
        System.runAs(testUser) {
            User user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'ZOUAQ', FirstName ='Laila' , email ='laila.zouaq@gmail.com'), 'TestFactoryDefaults.UserDefaults', true);            
            Test.startTest();
            Map<Id,String> mapBodyByUsrId = new Map<Id,String>();
            mapBodyByUsrId.put(user2.Id , ' that\'s a test mail ');
            ApprovalProcessActionsController.sendNotifMailToGrpMembers('Test mail ',mapBodyByUsrId );
            Test.stopTest();
            
        }   
    }
}