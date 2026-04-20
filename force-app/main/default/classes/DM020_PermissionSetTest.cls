/**
 * @author D&A TECHNOLOGIES
 * @date Création
 * @date Modification
 * @description
 */
@isTest
public with sharing class DM020_PermissionSetTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
   @IsTest
    public static void  getByNameTest() {
        System.runAs(testUser){
            PermissionSet per = new PermissionSet(Label = 'mockPs', Name = 'mockPs');
            insert per;
       	    Test.startTest();	
                PermissionSet per1 = DM020_PermissionSet.getByName('mockPs');
            Test.stopTest();
            System.assertEquals(per1.Id, per.Id);
        } 
    }
}