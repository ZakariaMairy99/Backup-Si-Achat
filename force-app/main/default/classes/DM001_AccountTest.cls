/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description : Test class for the Data manger of the Purchase Order
*/ 
@isTest
public with sharing class DM001_AccountTest {
    
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    
    @IsTest
    public static void  getListByIdsTest() {
        system.debug('>>> TEST METHOD getListByIdsTest<<<');
        
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(),'TestFactoryDefaults.AccountDefaults',true);
            Test.startTest();	
            List<Account> supplierList = DM001_Account.getListByIds(new Set<ID>{acc.Id});
            Test.stopTest();
            System.assertEquals(supplierList.size(), 1);
            System.debug('>>> TEST RESULT <<<');
            System.debug('supplierList: ' + supplierList);
        } 
    }
    
    @IsTest
    public static void  getAllTest() {
        system.debug('>>> TEST METHOD getAllTest<<<');
        
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(),'TestFactoryDefaults.AccountDefaults',true);
            Test.startTest();
            List<Account> supplierList = DM001_Account.getAll();
            Test.stopTest();
            System.assertEquals(supplierList.size(), 1);
            System.debug('>>> TEST RESULT <<<');
            System.debug('supplierList: ' + supplierList);
        }
    }
    //test methode gestlist by name
    @IsTest
    public static void  getListByNamesTest() {
        system.debug('>>> TEST METHOD getListByNamesTest<<<');
        
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(),'TestFactoryDefaults.AccountDefaults',true);
            Test.startTest();	
            List<Account> supplierList = DM001_Account.getListByNames(new List<String>{acc.Name});
            Test.stopTest();
            System.assertEquals(supplierList.size(), 1);
            System.debug('>>> TEST RESULT <<<');
            System.debug('supplierList: ' + supplierList);
        } 
    }
    
    @IsTest
    public static void  updateAccountsTest() {
        system.debug('>>> TEST METHOD updateAccountsTest<<<');
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(),'TestFactoryDefaults.AccountDefaults',true);
            List <Account> supplierListToUpdate = new List <Account> {acc};        
                Test.startTest();
            List <Account> supplierListUpdated = new List<Account>();
            for(Account acctUpdate  : supplierListToUpdate){
                acctUpdate.Name = 'Fournisseur Updated';
                supplierListUpdated.add(acctUpdate);
            }
            DM001_Account.updateAccounts(supplierListUpdated);
            Test.stopTest();
            System.debug('>>> TEST RESULT <<<');
            System.debug('supplierListUpdated : ' + supplierListUpdated);
        }
    }
    
    //to review 
    @IsTest
    public static void  updateWithResultsTest() {
        system.debug('>>> TEST METHOD updateWithResultsTest<<<');
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(),'TestFactoryDefaults.AccountDefaults',true);
            List <Account> supplierListToUpdate = new List <Account> {acc};
                Test.startTest();
            List <Account> supplierListUpdated = new List<Account>();
            for(Account acctUpdate  : supplierListToUpdate){
                supplierListUpdated.add(acctUpdate);
            }
            DM001_Account.updateWithResults(supplierListUpdated);
            Test.stopTest();
            System.debug('>>> TEST RESULT <<<');
            System.debug('supplierListUpdated : ' + supplierListUpdated);
        }
    }
    
    @IsTest
    public static void  insertAccountsTest() {
        system.debug('>>> TEST METHOD insertAccountsTest<<<');
        //set up test data         
        Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',false);
        List<Account> supplierListToInsert = new List<Account>();
        supplierListToInsert.add(acc); 
        
        //execute as an admin user : expecting list of one supplier inserted
        System.runAs(testUser){
            Test.startTest();	 					
            DM001_Account.insertAccounts(supplierListToInsert);
            Test.stopTest();
            System.assertEquals(supplierListToInsert.size(), 1);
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
            DM001_Account.insertWithResults(supplierListToInsert);
            Test.stopTest();
            System.assertEquals(supplierListToInsert.size(), 1);
            System.debug('>>> TEST RESULT <<<');
            System.debug('supplierListInserted : ' + supplierListToInsert); 
        }
    }
    
    //Workaround
    @IsTest
    public static void  deleteListTest() {
        system.debug('>>> TEST METHOD deleteListTest<<<');
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(),'TestFactoryDefaults.AccountDefaults',true);
            List <Account> supplierListToDelete = new List <Account> {acc};
                Test.startTest();
            DM001_Account.deleteList(supplierListToDelete);
            supplierListToDelete =DM001_Account.getListByIds(new Set<Id>{acc.Id});
            Test.stopTest();
            System.debug('>>> TEST RESULT <<<');
            System.assertEquals(supplierListToDelete.size(), 0);
            System.debug('Empty list: ' + supplierListToDelete); 
        }
        
    }
    @IsTest
    public static void getListWithSupplierEntitiesByFiltersTest(){
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(),'TestFactoryDefaults.AccountDefaults',true);
            Test.startTest();
            String filter= 'Id =  \'' + acc.Id + '\''; 
            
            List <Account> supplierList = DM001_Account.getListWithSupplierEntitiesByFilters(filter);
            System.assertEquals(supplierList.size(),1);
            Test.stopTest();
        }
    }
}