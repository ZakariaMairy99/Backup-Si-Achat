@isTest
public class CreateInvoicesBeforeMDBatchSchedulerTest {
static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    @testSetup 
    static void setup() {
          System.runAs(testUser) {       
          }
    }
        @isTest
    public static void CreateInvoicesTwoDaysBeforeMilestonesDateBatchSchedulerTest(){   
      	Test.StartTest();
        CreateInvoicesBeforeMDBatchScheduler testsche = new CreateInvoicesBeforeMDBatchScheduler();
        String sch = '0 0 22 * * ?';
        system.schedule('Test status Check', sch, testsche );
        Test.stopTest();

       }
    
    
}