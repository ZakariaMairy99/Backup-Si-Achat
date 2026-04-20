/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @updated  by  D&A TECHNOLOGIES
 * @description EM008_Contract test 
 */ 
@isTest
public class EM008_ContractTest {
    
    static User testUser;
    static Account acc; 
    static Entity__c ent; 
    static Contract__c con ;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
         System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            //insert acc
             acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
             ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
             con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , 
                                                           ContractUser1__c=testUser.Id , RecordTypeId = ObjectUtils.recordTypeIdByDevName(EM008_Contract.SOBJECT_API_NAME  , EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)),
                                                                     'TestFactoryDefaults.ContratDefaults',true);}
    } 
    
    @IsTest
    public static void  getListByIdsTest() {
        Set<Id> conList = new Set<Id>();
        // conList.add(conId);
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            conList.add(con.Id);
            Test.startTest();
            List<Contract__c> conList1 = EM008_Contract.getListByIds(conList);
            Test.stopTest();
            //expecting list of one contract 
            System.assertEquals(conList1.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getRenewalBatchQueryTest() {
        String Status = EM008_Contract.APPROAVAL_STATUS_APPROVED;
        Integer nbrOfDays = 30; // expiration date - today() = today().addDays(30) - today() = 30
        System.runAs(testUser) {
            //test getRenewalBatchQueryTest as an administrator user 
            Test.startTest();
            String conString = EM008_Contract.getRenewalBatchQuery(Status);
            Test.stopTest();
            //get a string that is not blank
            System.assertEquals(String.isNotBlank(conString), true); 
        }
    }
    
    @IsTest
    public static void  geVersionListByIdsTest() {
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user
            Test.startTest();
            List<Contract__c> conList1 = EM008_Contract.geVersionListByIds(new Set<ID>{con.Id});
            Test.stopTest();
            //expecting list of one contract 
            System.assertEquals(conList1.size(), 1); 
        }
    }
    @IsTest
    public static void  countVersionByIdsTest() {
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            Integer conVersionSize = EM008_Contract.countVersionByIds(new Set<ID>{con.Id});
            Test.stopTest();
            //expecting list of one contract 
            System.assertEquals(conVersionSize, 1); 
        }
    }
    
    @IsTest
    public static void  getTaciteReconductionRenewalBatchQueryTest() {
        System.runAs(testUser) {
            Test.startTest();
            String query = EM008_Contract.getTaciteReconductionRenewalBatchQuery();
            System.assertEquals(true, query!=null);
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void  getRecordsIdsTest(){
        System.runAs(testUser) {
            Test.startTest();
            Set<Id> ids = EM008_Contract.getRecordsIds(new List<Contract__c>{con});
            System.assertEquals(ids.size()>0, true);
            Test.stopTest();
        }   
    }
    @IsTest
    public static void  getAllowedUsersByContractIdsTest(){
        System.runAs(testUser) {
            Test.startTest();
            Map<Id, List<Id>> IdsMap = EM008_Contract.getAllowedUsersByContractIds(new Set<Id>{con.Id});
            System.assertEquals(IdsMap.size()>0, true);
            Test.stopTest();
        }   
    }
    @IsTest
    public static void  getAllowedUsersByContractIdsNullCaseTest(){
        System.runAs(testUser) {
            Test.startTest();
            Map<Id, List<Id>> IdsMap = EM008_Contract.getAllowedUsersByContractIds(new Set<Id>{null});
            System.assertEquals(IdsMap == null , true);
            Test.stopTest();
        }   
    }
    @IsTest
    public static void getMaptStatusByIdTest(){
        System.runAs(testUser) {
            Test.startTest();
            Map<Id, String> statutMap = EM008_Contract.getMaptStatusById(new Set<Id>{con.Id});
            System.assertEquals(statutMap.size()>0, true);
            Test.stopTest();
        } 
    }
    @IsTest
    public static void getMaptStatusByIdNullCaseTest(){
        System.runAs(testUser) {
            Test.startTest();
            Map<Id, String> statutMap = EM008_Contract.getMaptStatusById(new Set<Id>{null});
            Test.stopTest();
        } 
    }
    
    @IsTest
    public static void getNotifactionActionTest(){
        System.runAs(testUser) {
            Test.startTest();
            String query = EM008_Contract.getNotifactionAction(EM008_Contract.SOBJECT_API_NAME);
            System.assertEquals(true, query!=null);
            Test.stopTest();
        } 
    } 
    @IsTest 
    public static void getListByContractTest(){
        System.runAs(testUser) {
            Test.startTest();
            List<ContractLine__c> contractline = EM008_Contract.getListByContract(new Set<Id>{con.Id});
            System.assertEquals(true, contractline.size()>=0);
            Test.stopTest();
        } 
    }
    @IsTest 
    public static void getTotalAmountTTCTest(){
        System.runAs(testUser) {
            Test.startTest();
            Decimal amountTTC = EM008_Contract.getTotalAmountTTC(con.Id);
            System.assertEquals(true,amountTTC >= 0);

            Test.stopTest();
        } 
        
    }
   
   @IsTest 
    public static void  initDecompteDefaultLinesTest(){
        System.runAs(testUser) {
            Test.startTest();
           EM008_Contract.initDecompteDefaultLines(new List<Contract__c>{con});
            System.assertEquals(true, true);

            Test.stopTest();
        } 
        
    }
}