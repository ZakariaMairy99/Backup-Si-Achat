/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class EM020_PermissionSetTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
   @IsTest
    public static void  getIdByNameTest() {
        System.runAs(testUser){
            PermissionSet per = new PermissionSet(Label = 'mockPs', Name = 'mockPs');
            insert per;
       	    Test.startTest();	
                Id perId = EM020_PermissionSet.getIdByName('mockPs');
            Test.stopTest();
            System.assertEquals(perId, per.Id);
        } 
    }
}