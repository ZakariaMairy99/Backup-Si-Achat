/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class EM028_ProfileTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void  getAdminProfileTest() {
        System.runAs(testUser){
            Test.startTest();	
                Profile result = EM028_Profile.getAdminProfile();
            Test.stopTest();
            System.assert(result != null);
        } 
    }
}