/**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description ApprovalProcessService test class
     */

    @isTest
    public class ApprovalProcessServiceTest {
        static User testUser , user1 , user2 , user3 , user4 ;
        static Id profId ;
        static Account acc;
        static Entity__c ent ;
        static CostCenter__c cc ;
        static VATCode__c tva;
        static ApprovalMatrixParameter__c poAppMatx  ,  poAppMatx2 , poAppMatx3 , poAppMatx4 ,poAppMatx5 ;
        static  PurchaseOrder__c da ;
        static  OrderForm__c ord;
        static PurchasingLine__c[] pl;
        static Reception__c rec;
        static ApprovalMatrixParameter__c recepAppMatx , recepAppMatx2 , recepAppMatx3 , invAppMatx , invAppMatx2 , invAppMatx3;
        static Invoice__c invoice ;
        static InvoiceLine__c invLine ;

    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        profId =TestFactoryDefaults.getProfileAdminId();
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            user1 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);

            user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test2', FirstName ='TEST2'), 'TestFactoryDefaults.UserDefaults',true);
            user3 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test3', FirstName ='TEST3'  ), 'TestFactoryDefaults.UserDefaults',true);
                user4 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test4', FirstName ='TEST4'), 'TestFactoryDefaults.UserDefaults',true);
            
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
        
            
            poAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='PurchaseOrder__c',Country__c = 'MA' , Approval__c=user1.Id , MinAmount__c=1,
                            CostCenterCode__c=cc.CostCenterCode__c , Role__c ='DAF'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
                
            poAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='PurchaseOrder__c',Country__c = 'MA', Approval__c=user1.Id, MinAmount__c=1,
                            CostCenterCode__c=cc.CostCenterCode__c ,Role__c ='PDG'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            
            poAppMatx3 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='PurchaseOrder__c',Country__c = 'MA' , Approval__c=user3.Id, MinAmount__c=1,
                            CostCenterCode__c=cc.CostCenterCode__c , Role__c ='Propriétaire du budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true); 
            
            poAppMatx4 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='PurchaseOrder__c',Country__c = 'MA' , Approval__c=user4.Id, MinAmount__c=1,
                            CostCenterCode__c=cc.CostCenterCode__c , Role__c ='ACHAT'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
                
            poAppMatx5 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='PurchaseOrder__c',Country__c = 'MA' , Approval__c=testUser.Id, MinAmount__c=1,
                            CostCenterCode__c=cc.CostCenterCode__c ,  Role__c ='Correspondant budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
                

            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id , RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME , 'Demande_D_achat_Avec_Catalogue')  ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            // insert order form
            ord = (OrderForm__c)TestFactory.createSObject(new OrderForm__c(Provider__c = acc.Id, PurshaseOrder__c = da.Id  ), 'TestFactoryDefaults.OrderFormDefaults',true); 
            
            pl =  (PurchasingLine__c[])TestFactory.createSObjectList(new PurchasingLine__c(PurchaseOrder__c = da.Id , TVACode__c = tva.Id, OrderForm__c = ord.Id,Entity__c = ent.Id ,Quantity__c = 5 , UnitPriceHT__c =12
                                                                                                                , RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM004_PurchasingLine.SOBJECT_API_NAME  , 'PurchasingLineWithCatalog') ),2, 
                                                                                'TestFactoryDefaults.PurchasingLineDefaults',true);
           rec = (Reception__c)TestFactory.createSObject(new Reception__c(CurrencyIsoCode='MAD',purchaseOrder__c = da.Id, OrderForm__c = ord.Id , RecordTypeId = EM006_Reception.RT_ByQuantity ), 'TestFactoryDefaults.ReceptionDefaults',true);
        
            
            recepAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Reception__c',Country__c = 'MA' , Approval__c=user1.Id , MinAmount__c=1, RecordTypeDevelopperName__c = '',
                            CostCenterCode__c=cc.CostCenterCode__c , Role__c ='ACHAT'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
                
            recepAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Reception__c',Country__c = 'MA', Approval__c=user1.Id, MinAmount__c= 1 , RecordTypeDevelopperName__c = '',
                            CostCenterCode__c=cc.CostCenterCode__c ,Role__c ='Propriétaire du budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            
            recepAppMatx3 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Reception__c',Country__c = 'MA' , Approval__c=user3.Id, MinAmount__c=1, RecordTypeDevelopperName__c = '',
                            CostCenterCode__c=cc.CostCenterCode__c , Role__c ='Correspondant budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true); 

            invoice =  (Invoice__c)TestFactory.createSObject(new Invoice__c(recordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_ORDER_FORM_INVOICE_RECORD_TYPE_DEV_NAME),
                                                    Status__c = EM012_Invoice.STATUS_EN_COURS_CREATION , OrderForm__c = ord.Id , PaymentMethod__c = 'B' ), 'TestFactoryDefaults.InvoiceDefaults',true);
            
           
            invAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Invoice__c',Country__c = 'MA' , Approval__c=user1.Id , MinAmount__c = null,
                            CostCenterCode__c=cc.CostCenterCode__c , Role__c ='ACHAT'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
                
            invAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Invoice__c',Country__c = 'MA', Approval__c=user1.Id, MinAmount__c =  null ,
                            CostCenterCode__c=cc.CostCenterCode__c ,Role__c ='Propriétaire du budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            
            invAppMatx3 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Invoice__c',Country__c = 'MA' , Approval__c=user3.Id, MinAmount__c = null,
                            CostCenterCode__c=cc.CostCenterCode__c , Role__c ='Correspondant budget'), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true); 
            invLine = (InvoiceLine__c)TestFactory.createSObject(new InvoiceLine__c(Invoice__c = invoice.Id,	TVACode__c= tva.Id,PurchasingLine__c = pl[0].Id , UnitPriceHT__c = 250 , Quantity__c=12 ,Entity__c = ent.Id ), 'TestFactoryDefaults.InvoiceLineDefaults',true);
                

            }
    } 



        @IsTest
    public static void  setDefaultApprovalProcessStepsPOCaseTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            ApprovalProcessService.setDefaultApprovalProcessSteps(da.Id);
            Test.stopTest();
            }
    }
    @IsTest
    public static void  setDefaultApprovalProcessStepsReceptionCaseTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            ApprovalProcessService.setDefaultApprovalProcessSteps(rec.Id);
            Test.stopTest();
            }
    }
        @IsTest
    public static void  setDefaultApprovalProcessStepsInvoiceCaseTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            ApprovalProcessService.setDefaultApprovalProcessSteps(invoice.Id);
            Test.stopTest();
            }
    }
    }