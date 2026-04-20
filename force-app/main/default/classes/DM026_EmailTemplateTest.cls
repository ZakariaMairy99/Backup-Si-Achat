/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class DM026_EmailTemplateTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void  getListByDeveloperNameTest() {
        System.runAs(testUser){
            List<EmailTemplate> emailTmpls = EM026_EmailTemplate.getRecordsByFilter('LIMIT 1');
            Test.startTest();	
                if(emailTmpls.size()>0){
                    List<EmailTemplate> result = DM026_EmailTemplate.getListByDeveloperName(new Set<String>{emailTmpls.get(0).DeveloperName});
                    System.assert(result.size() > 0);
                }else{
                    //error no template founded in this org
                    System.assert(false);
                }
            Test.stopTest();
        } 
    }
}