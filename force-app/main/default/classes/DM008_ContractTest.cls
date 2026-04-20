/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description DM008_Contract test class
*/

@isTest
public class DM008_ContractTest {
    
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
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
           
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id ), 'TestFactoryDefaults.ContratDefaults',true);
        }
    } 
    
    
    @IsTest
    public static void  getListByIdsTest() {
        Set<Id> conList = new Set<Id>();
        conList.add(con.Id);
        System.runAs(testUser) {
            
            Test.startTest();
            List<Contract__c> conList1 = DM008_Contract.getListByIds(conList);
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
            String conString = DM008_Contract.getRenewalBatchQuery(Status);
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
            List<Contract__c> conList1 = DM008_Contract.geVersionListByIds(new Set<ID>{con.Id});
            Test.stopTest();
            //expecting list of one contract 
            System.assertEquals(conList1.size(), 1); 
        }
    }
    @IsTest
    public static void  geVersionListByIdWithInitialContractNotNullCaseTest() {
        
        System.runAs(testUser) {
            //test getListByBCIdsTest as an administrator user 
            Test.startTest();
            List<Contract__c> conList1 = SM003_AddContractNewVersion.cloneContracts(new Set<Id>{con.Id}, '' , false);
            Contract__c thirdElement = conList1[0];
            List<Contract__c> conList2 = DM008_Contract.geVersionListByIds(new Set<ID>{thirdElement.Id});           
            Test.stopTest();
            //expecting list of one contract 
            System.assertEquals(conList2.size() > 0, true); 
        }
    }
    @IsTest
    public static void  geVersionListByIdsNullCaseTest() {
        
        System.runAs(testUser) {
            Test.startTest();
            List<Contract__c> conList1 = DM008_Contract.geVersionListByIds(null);
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void  countVersionByIdsTest() {
       
        Id recordId2 = null;
        System.runAs(testUser) { 
            Test.startTest();
            Integer res1 = DM008_Contract.countVersionByIds(new Set<ID>{con.Id});
            Integer res2 = DM008_Contract.countVersionByIds(new Set<ID>{recordId2});
            Test.stopTest();
            System.assertEquals(res1 == 1 && res2 == 0, true ); 
        }
    }
    
    @IsTest
    public static void  getTaciteReconductionRenewalBatchQueryTest() {
        
        con.EffectiveEndDate__c = date.newInstance(2020,6,6);
        con.TacitlyRenewed__c = True;
        con.ExpirationDate__c = System.TODAY();
        System.runAs(testUser) {
            Test.startTest();
            String query = DM008_Contract.getTaciteReconductionRenewalBatchQuery();
            System.assertEquals(true, query!=null);
            Test.stopTest();
        }
    }
    @IsTest
    public static void getNotifactionActionTest(){
        System.runAs(testUser) {
            Test.startTest();
            String query = DM008_Contract.getNotifactionAction(EM008_Contract.SOBJECT_API_NAME);
            System.assertEquals(true, query!=null);
            Test.stopTest();
        } 
    }
}