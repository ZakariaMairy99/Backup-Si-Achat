/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class DM024_OrgWideEmailAddressTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void  getListByDisplayNameTest() {
        System.runAs(testUser){
            List<OrgWideEmailAddress> orgEmails = EM024_OrgWideEmailAddress.getRecordsByFilter('Limit 1');
            Test.startTest();
               if(orgEmails.size()>0){
                   List<OrgWideEmailAddress> result = DM024_OrgWideEmailAddress.getListByDisplayName(new Set<String>{orgEmails.get(0).DisplayName});
                   System.assertEquals(result.size(), 1);
               }else{
                //error no OrgWideEmailAddress founded in this org
                System.assert(false);
               }   	
            Test.stopTest();
        } 
    }
}