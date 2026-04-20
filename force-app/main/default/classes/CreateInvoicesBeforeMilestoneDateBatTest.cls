@isTest
    public class CreateInvoicesBeforeMilestoneDateBatTest {

    static User testUser;
    static  Account acc;
    static Entity__c ent ;
    static  VATCode__c tva ;
    static Contract__c milestoneContrat ;
    static  ContractLine__c milestoneConLine ;
    static Budget__c bud1;
    static PurchaseFamilyCode__c pfc ;
    static CostCenter__c cc ;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
        
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , PaymentMethod__c = 'B',
                                                                                        RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID ,PaymentConditions__c = '0001',
                                                                                        ExpirationDate__c= Date.newInstance(System.today().year()+1, 1, 31)), 
                                                                                    'TestFactoryDefaults.ContratDefaults',true);      
            
            bud1 =  (Budget__c)TestFactory.createSObject(new Budget__c(PurchaseFamilyCode__c = pfc.Id , CostCenter__c = cc.Id , BudgetAmount__c = 5000000 ,
                                                                       Entity__c= ent.Id , Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            
            milestoneConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                    RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID ,
                                                                                    PurchaseFamilyCode__c = pfc.Id , CostCenter__c = cc.Id ,
                                                                                    Status__c = EM009_ContractLine.STATUS_ENCOURS,
                                                                                    MilestoneDate__c = Date.newInstance(System.today().year(), System.today().month(), System.today().day()-1)                          ),
                                                                                    'TestFactoryDefaults.ContractLineDefaults',true);      
            }
    } 

        @isTest
    public static void CreateInvoicesTwoDaysBeforeMilestonesDateBatchTest(){ 

        System.runAs(testUser) {
            milestoneContrat.Status__c = EM008_Contract.APPROAVAL_STATUS_APPROVED;
            ObjectUtils.updateByPassingValidation(milestoneContrat);
        Test.startTest();
        CreateInvoicesBeforeMilestonesDateBatch crcb = new CreateInvoicesBeforeMilestonesDateBatch();
        Id batchId = Database.executeBatch(crcb,200);
        Test.stopTest();
        List<Invoice__c> createdInvoices = EM012_Invoice.getInvoicesofContract(new Set<Id>{milestoneContrat.Id});
        System.debug(' createdInvoices '+createdInvoices); 
       	List<InvoiceLine__c> createdInvoiceLines = EM016_InvoiceLine.getListByInvoiceIds(new Set<Id>{createdInvoices[0].Id});

       System.assertEquals(createdInvoices.size()>0, true);
      	System.assertEquals(createdInvoiceLines.size()>0, true);

        }
    }
    }