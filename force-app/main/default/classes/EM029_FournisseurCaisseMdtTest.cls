/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description ApprovalProcessActionsController test class
 */
@IsTest
public class EM029_FournisseurCaisseMdtTest {
    static User testUser;
    static Id profId;
    static Account acc ;
    static Entity__c ent ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        profId =TestFactoryDefaults.getProfileAdminId();
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
            System.runAs(testUser) {
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            
        }
    } 
        @IsTest
    public static void  getListByEntityCodeTest() {
        //set up test data
        System.runAs(testUser) {
	    	Test.startTest();
            List<FournisseurCaisseSettings__mdt> result = EM029_FournisseurCaisseMdt.getListByEntityCode( new Set<String>{ent.EntityCode__c});
            Test.stopTest();
            System.assertEquals(result.size() > 0, true); 
         }
    }
}