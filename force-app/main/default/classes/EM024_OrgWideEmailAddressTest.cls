/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class EM024_OrgWideEmailAddressTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
   @IsTest
    public static void  getRecordByDisplayNameTest() {
        System.runAs(testUser){
            List<OrgWideEmailAddress> orgEmails = EM024_OrgWideEmailAddress.getRecordsByFilter('Limit 1');   
            Test.startTest();	
                if(orgEmails.size()>0){
                   OrgWideEmailAddress result = EM024_OrgWideEmailAddress.getRecordByDisplayName(orgEmails.get(0).DisplayName);
                   System.assertEquals(result.Id, orgEmails.get(0).Id);
                }else{
                    //error no OrgWideEmailAddress founded in this org
                    System.assert(false);
                }
            Test.stopTest();
        } 
    } 
    
   @IsTest
    public static void  getMapDisplayNameAdressIdTest() {
        System.runAs(testUser){
            List<OrgWideEmailAddress> orgEmails = EM024_OrgWideEmailAddress.getRecordsByFilter('Limit 1');   
            Test.startTest();	
                if(orgEmails.size()>0){
                    Map<String, Id> result = EM024_OrgWideEmailAddress.getMapDisplayNameAdressId(new Set<String>{orgEmails.get(0).DisplayName});
                   System.assertEquals(result.size(), 1);
                }else{
                    //error no OrgWideEmailAddress founded in this org
                    System.assert(false);
                }
            Test.stopTest();
        } 
    }
}