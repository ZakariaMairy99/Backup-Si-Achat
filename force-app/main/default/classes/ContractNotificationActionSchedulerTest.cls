/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description TaciteReconductionRenewalScheduler test class
 */
@isTest
public class ContractNotificationActionSchedulerTest {
static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

        @isTest
    	public static void ContractNotificationActionSchedulerTest(){   
            Test.StartTest();
            ContractNotificationActionScheduler testsche = new ContractNotificationActionScheduler();
            String sch = '0 0 23 31 12 ? *';
            system.schedule('Test status Check', sch, testsche );
            Test.stopTest();

       }
}