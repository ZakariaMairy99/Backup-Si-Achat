/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description : Test class for the Data manger of the Purchase Order
*/ 
@isTest
public class EM001_AccountTest {
    
	static User testUser;
    static Account acc;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
    	acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
        }
    }
    @IsTest
    public static void  getListIdTest() {
        system.debug('>>> TEST METHOD getListIdTest<<<');
        //set up test data    
        List<Account> accList = new List<Account> {acc};
        //execute as an admin user : expecting list of Ids from an account list
        System.runAs(testUser){
        Test.startTest();
        List<Id> IdList = EM001_Account.getListId(accList);
        Test.stopTest();
        System.assertEquals(IdList.size(), 1);
        System.debug('>>> TEST RESULT <<<');
        System.debug('IdList: ' + IdList);
    	}
    }
        
    @IsTest
    public static void  getListByIdsTest() {
        system.debug('>>> TEST METHOD getListByIdsTest<<<');
        //set up test data         
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
        Test.startTest();
        List<Account> supplierList = EM001_Account.getListByIds(new Set<ID>{acc.Id});
        Test.stopTest();
        System.assertEquals(supplierList.size(), 1);
        System.debug('>>> TEST RESULT <<<');
        System.debug('supplierList: ' + supplierList);
        }
    }
    
    @IsTest
    public static void  getAllTest() {
        system.debug('>>> TEST METHOD getAllTest<<<');
        //set up test data          
        System.runAs(testUser){
            //execute as an admin user : expecting list of one supplier
            Test.startTest();
            List<Account> supplierList = EM001_Account.getAll();
            Test.stopTest();
            System.assertEquals(supplierList.size(), 1);
            System.debug('>>> TEST RESULT <<<');
        	System.debug('supplierList: ' + supplierList);
        }
    }

    @IsTest
    public static void  getListByNamesTest() {
        system.debug('>>> TEST METHOD getListByNamesTest<<<');
        //set up test data         
        
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
        Test.startTest();
        List<Account> supplierList = EM001_Account.getListByNames(new List<String>{acc.Name});
        Test.stopTest();
        System.assertEquals(supplierList.size(), 1);
        System.debug('>>> TEST RESULT <<<');
        System.debug('supplierList: ' + supplierList);
        }
    }
    
    //to add list state before and after test
    @IsTest
    public static void  updateAccountsTest() {
        system.debug('>>> TEST METHOD updateAccountsTest<<<');
        //set up test data         
        List <Account> supplierListToUpdate = new List <Account>{acc}; 
        // no need to have supplierListToUpdate. loop directly the query in line 82. added by Mohamed
        // best ractice :  add condition where. if we have more than 50000 records you will get exception      
        //execute as an admin user : expecting list of one supplier
        System.runAs(testUser){
        Test.startTest();
        	List <Account> supplierListUpdated = new List<Account>();
        	for(Account acctUpdate  : supplierListToUpdate){
            	acctUpdate.Name = 'Fournisseur Updated';
            	supplierListUpdated.add(acctUpdate);
        	}
        	EM001_Account.updateAccounts(supplierListUpdated);
        Test.stopTest();
        System.debug('>>> TEST RESULT <<<');
        System.debug('supplierListUpdated : ' + supplierListUpdated);
        }
    }
    
    //to review 
    @IsTest
    public static void  updateWithResultsTest() {
        system.debug('>>> TEST METHOD updateWithResultsTest<<<');
        //set up test data         
        List <Account> supplierListToUpdate = new List <Account>{acc};   
        //execute as an admin user : expecting list of one supplier udpated
        System.runAs(testUser){
        Test.startTest();
        	List <Account> supplierListUpdated = new List<Account>();
        	for(Account acctUpdate  : supplierListToUpdate){
            	supplierListUpdated.add(acctUpdate); //????????
        	}
        	EM001_Account.updateWithResults(supplierListUpdated);
        Test.stopTest();
        System.debug('>>> TEST RESULT <<<');
        System.debug('supplierListUpdated : ' + supplierListUpdated);
        }
    }

    @IsTest
    public static void  insertAccountsTest() {
        system.debug('>>> TEST METHOD insertAccountsTest<<<');
        //set up test data      
        Account acc = (Account)TestFactory.createSObject(new Account(Name='test123'), 'TestFactoryDefaults.AccountDefaults',false);
        List<Account> supplierListToInsert = new List<Account>();
        supplierListToInsert.add(acc); 
       	
        //execute as an admin user : expecting list of one supplier inserted
        System.runAs(testUser){
        Test.startTest();	 					
            EM001_Account.insertAccounts(supplierListToInsert);
        Test.stopTest();
        System.assertEquals(supplierListToInsert.size(), 1);
        System.debug('>>> TEST RESULT <<<');
        }
    }

    @IsTest
    public static void  insertWithResultsTest() {
        system.debug('>>> TEST METHOD insertWithResultsTest<<<');
        //set up test data         
        Account acc1 = new Account();
        List<Account> supplierListToInsert = new List<Account>();
        supplierListToInsert.add(acc1); 
       	
        //execute as an admin user : expecting list of one supplier inserted using Database.SaveResult
        System.runAs(testUser){
        Test.startTest();	 					
            EM001_Account.insertWithResults(supplierListToInsert);
        Test.stopTest();
        System.assertEquals(supplierListToInsert.size(), 1);
        System.debug('>>> TEST RESULT <<<');
        System.debug('supplierListInserted : ' + supplierListToInsert); 
        }
    }
    
    @IsTest
    public static void  deleteListTest() {
         system.debug('>>> TEST METHOD deleteListTest<<<');
        //set up test data         
        List <Account> supplierListToDelete = new List <Account>{acc}; 
        
        //execute as an admin user : expecting empty list
        System.runAs(testUser){
            Test.startTest();
        		EM001_Account.deleteList(supplierListToDelete);
            	supplierListToDelete = EM001_Account.getAll(); 
            Test.stopTest();
        	System.debug('>>> TEST RESULT <<<');
            System.assertEquals(supplierListToDelete.size(), 0);
        	System.debug('Empty list: ' + supplierListToDelete); 
        }
        
    }
    
    @IsTest
    public static void  getMapSousIDHsouByIdsTest() {
        system.debug('>>> TEST METHOD getMapSousIDHsouByIdsTest<<<');
        //set up test data         
        //execute as an admin user : expecting map<String,Account>
        System.runAs(testUser){
        Test.startTest();
        Map<String,Account> accountMap = EM001_Account.getMapSousIDHsouByIds(new Set<ID>{acc.Id});
        Test.stopTest();
        System.assertEquals(accountMap.size(), 1);
        System.debug('>>> TEST RESULT <<<');
        System.debug('accountMap: ' + accountMap);
        }
    }
    @IsTest
    public static void  getListWithSupplierEntitiesByFiltersTest(){
        System.runAs(testUser){
        Test.startTest();
        List<Account> account = EM001_Account.getListWithSupplierEntitiesByFilters('');
        Test.stopTest();
        System.assertEquals(account.size(), 0);
        System.debug('>>> TEST RESULT <<<');
        }
    }
}