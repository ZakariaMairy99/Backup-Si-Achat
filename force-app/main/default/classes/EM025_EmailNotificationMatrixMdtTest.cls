/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class EM025_EmailNotificationMatrixMdtTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void  getListUsingFiltersTest() {
        System.runAs(testUser){
            List<EmailNotificationMatrix__mdt> emailMat = EM025_EmailNotificationMatrixMdt.getRecordsByFilter('WHERE IsActive__c = true LIMIT 1');
            Test.startTest();
                if(emailMat!=null && emailMat.size()>0){
                    List<EmailNotificationMatrix__mdt> result = EM025_EmailNotificationMatrixMdt.getListUsingFilters
                                                                                   (new Set<String>{emailMat.get(0).Object__c},
                                                                                    new Set<String>{emailMat.get(0).NotificationType__c},
                                                                                    new Set<String>{emailMat.get(0).Country__c});
                    System.assert(result.size() > 0);
                }else{
                    //error no result founded in this metaData (il faut assurer qu'il est bien remplie)
                    System.assert(false);
                }   	
            Test.stopTest();
        } 
    }
}