/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification 
 * @description
 */
@isTest
public with sharing class LookupControllerTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
   @IsTest
    public static void  lookUpTest() {
       	System.runAs(testUser){
            Test.startTest();
                List<sObject> lst = LookupController.lookUp('','User','',testUser.Id,'Id,Name');
                System.assertEquals(lst.size(), 1);
       	    Test.stopTest();
        } 
    }
}