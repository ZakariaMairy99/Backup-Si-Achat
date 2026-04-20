@isTest
public class GenerateMileStoneControllerTest {
    
    static User testUser;
    static  Account acc ;
    static Entity__c ent;
    static VATCode__c tva ;
    static  Contract__c milestoneContrat ;
    static ContractLine__c milestoneConLine , milestoneConLine2 ;
    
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
            //insert contract
            milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                                                      RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID), 
                                                                      'TestFactoryDefaults.ContratDefaults',true);
            //insert contractLine
            milestoneConLine =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                               RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID , Recurrent__c = true),
                                                                           'TestFactoryDefaults.ContractLineDefaults',true);
            milestoneConLine2 =  (ContractLine__c)TestFactory.createSObject(new ContractLine__c(Contract__c = milestoneContrat.Id ,Entity__c = ent.Id , TVACode__c = tva.Id ,
                                                                                                RecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID),
                                                                            'TestFactoryDefaults.ContractLineDefaults',true);
            
        }
    } 
    
    @IsTest
    public static void getMileStoneByIdTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> clList = GenerateMileStoneController.getMileStoneById(milestoneContrat.Id);
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(clList.size()>0, true); 
        }
    }
    @IsTest
    public static void getFieldSetTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            String fieldset=GenerateMileStoneController.getFieldSet(EM009_ContractLine.SOBJECT_API_NAME , EM009_ContractLine.MILESTONE_FIELDSET_NAME );
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(fieldset!=null, true); 
        } 
    }
    @IsTest
    public static void getFieldSetExceptionCaseTest(){
        System.runAs(testUser) {
            Test.startTest();
            String fieldset=GenerateMileStoneController.getFieldSet('' , '' );
            Test.stopTest();
        } 
    }
    @IsTest
    public static void GenerateMileStonesTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<ContractLine__c> clList = GenerateMileStoneController.GenerateMileStones(new List<ContractLine__c>{milestoneConLine}, System.today().addYears(1));
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(clList.size()>0, true); 
        }      
    }
    @IsTest
    public static void GenerateMileStonesNullCaseTest(){
        System.runAs(testUser) {
            Test.startTest();
            ContractLine__c cl = new ContractLine__c();
            List<ContractLine__c> clList = GenerateMileStoneController.GenerateMileStones(new List<ContractLine__c>{cl} , System.today() );
            Test.stopTest();
            System.assertEquals(clList == null, true); 
        }      
    }
    @IsTest
    public static void getContractByIdTest(){
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Contract__c con = GenerateMileStoneController.getContractById(milestoneContrat.Id);
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(con != null, true); 
        } 
    }
    @IsTest
    public static void getContractByIdNullCaseTest(){
        System.runAs(testUser) {
            Test.startTest();
            Contract__c con = GenerateMileStoneController.getContractById(null);
            Test.stopTest();
            System.assertEquals(con == null, true); 
        } 
    }
    @IsTest
    public static void deleteExistingdMilestonesTest(){
        ContractLine__c cl = [SELECT Id , Status__c  FROM ContractLine__c LIMIT 1];
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            GenerateMileStoneController.deleteExistingdMilestones(new List<ContractLine__c>{milestoneConLine});
            Test.stopTest();
        }
        
    }
    @IsTest 
    public static void countAllMilestonesTest(){
        System.runAs(testUser) {
            Test.startTest();
            Integer countedMilestones = GenerateMileStoneController.countAllMilestones(milestoneContrat.Id);
            Test.stopTest();
            System.assertEquals(countedMilestones >0 , true); 
        }
    }
    @IsTest 
    public static void replaceMilestonesTest(){
        System.runAs(testUser) {
            Test.startTest();
            List<ContractLine__c> clList = GenerateMileStoneController.replaceMilestones(new List<ContractLine__c>{milestoneConLine}, System.today().addYears(1));
            Test.stopTest();
            System.assertEquals(clList.size()>0, true); 
        } 
    }
}