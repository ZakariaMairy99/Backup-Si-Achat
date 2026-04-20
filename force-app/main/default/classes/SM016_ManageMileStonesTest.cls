@isTest
public class SM016_ManageMileStonesTest {
    static User testUser;
    static  Account acc ;
    static Entity__c ent ;
    static VATCode__c tva , tva2 ;
    static Contract__c milestoneContrat ;
    static ContractLine__c milestoneConLine , milestoneConLine2;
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
            //code tva 
            tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            tva2 =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id ,Name = 'V3 - (TVA NON DEDUCTIBLE CHARGES 14%)', 
                                                                         VAT__c = 14, VATCodeNumber__c = 'V3'  ),
                                                          'TestFactoryDefaults.VATCodeDefaults',true);
            //insert contract
            milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                      RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID ), 
                                                                      'TestFactoryDefaults.ContratDefaults',true);
            milestoneConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                               RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID , Recurrent__c = true),
                                                                           'TestFactoryDefaults.ContractLineDefaults',true);
            milestoneConLine2 =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID),
                                                                            'TestFactoryDefaults.ContractLineDefaults',true);        
        }
    } 
    

    //List<ContractLine__c> CreateMileStoneVersion(Set<Id> clIds  , Date EndDate)
    @IsTest
    public static void CreateMileStoneVersionUsingMoisFrequency(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> conLineList = SM016_ManageMileStones.CreateMileStoneVersion(new Set<ID>{milestoneConLine.Id} , System.today().addYears(1));
            Test.stopTest();
            System.assertEquals(conLineList.size(), 11); 
        }
    }
    @IsTest
    public static void CreateMileStoneVersionUsingTrimestreFrequency(){      
        System.runAs(testUser) {
            milestoneContrat.Frequency__c='Trimestre';
            update milestoneContrat;
            Test.startTest();
            List<ContractLine__c> conLineList = SM016_ManageMileStones.CreateMileStoneVersion(new Set<ID>{milestoneConLine.Id} , System.today().addYears(1));
            Test.stopTest();
            System.assertEquals(conLineList.size(), 4); 
        }
    }
    @IsTest
    public static void CreateMileStoneVersionUsingSemestreFrequency(){        
        System.runAs(testUser) {
            milestoneContrat.Frequency__c='Semestre';
            update milestoneContrat;
            Test.startTest();
            List<ContractLine__c> conLineList = SM016_ManageMileStones.CreateMileStoneVersion(new Set<ID>{milestoneConLine.Id} , System.today().addYears(1));
            Test.stopTest();
            System.assertEquals(conLineList.size(), 1); 
        }
    }
    @IsTest
    public static void CreateMileStoneVersionNullCase(){
        
        System.runAs(testUser) {
            milestoneContrat.Frequency__c='Semestre';
            update milestoneContrat;
            Test.startTest();
            List<ContractLine__c> conLineList = SM016_ManageMileStones.CreateMileStoneVersion(null , null);
            Test.stopTest();
        }
    }
    @IsTest
    public static void updateCLMontantTVATest(){
        
        System.runAs(testUser) {
            Test.startTest();
            SM016_ManageMileStones.updateCLMontantTVA(new List<ContractLine__c>{milestoneConLine}, new Set<Id>{tva.Id});
            Test.stopTest();
            System.assertEquals(milestoneConLine.TVAAmount__c == 100, true); 
        }   
    }
    @IsTest
    public static void handleBeforeUpdateTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> conLineList = SM016_ManageMileStones.CreateMileStoneVersion(new Set<ID>{milestoneConLine.Id} , System.today().addYears(1));
            conLineList[2].HTAmount__c=45000;
            update conLineList[2];
            Test.stopTest();
            System.assertEquals(conLineList[2].HTAmount__c == 45000, true); 
        }
    }
}