/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description 
 */

@isTest
public with sharing class EM019_TaskTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

    
    @IsTest
    public static void  getListByFiltersTest() {
         System.runAs(testUser){
    	    Task task = (Task)TestFactory.createSObject(new Task(Status ='Open' ,  OwnerId = testUser.Id),'TestFactoryDefaults.TaskDefaults',true);
             System.debug('task '+task);
            Test.startTest();
            	List<Task> taskList = EM019_Task.getListByFilters(new Set<ID>{null},new Set<ID>{testUser.Id},'Open');
            Test.stopTest();
            System.assertEquals(taskList.size(), 1);
        }
    }
}