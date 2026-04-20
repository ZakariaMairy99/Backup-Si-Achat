/** 
* @author D&A TECHNOLOGIES
* @date Création 

* @description :
*/ 
@isTest
public class DM019_TaskTest {
	
    static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void  getListByFiltersTest() {
         System.runAs(testUser){
    	    Task task = (Task)TestFactory.createSObject(new Task(Status ='Open' ,  OwnerId = testUser.Id),'TestFactoryDefaults.TaskDefaults',true);
            Test.startTest();
            	List<Task> taskList = DM019_Task.getListByFilters(new Set<ID>{null},new Set<ID>{testUser.Id},'Open');
            Test.stopTest();
            System.assertEquals(taskList.size(), 1);
        }
    }
}