@isTest
public class CreateRenewalContractBatchSchedulerTest {
static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

        @isTest
    public static void CreateRenewalContratSchedulerTest(){   
      	Test.StartTest();
        CreateRenewalContractBatchScheduler testsche = new CreateRenewalContractBatchScheduler();
        String sch = '0 0 23 * * ?';
        system.schedule('Test status Check', sch, testsche );
        Test.stopTest();

       }
    
}