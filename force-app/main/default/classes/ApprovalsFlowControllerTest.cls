/**
 * @author D&A TECHNOLOGIES
 * @date Création 16/09/2020
 * @description ApprovalsFlowController test class
 */
@IsTest
public class ApprovalsFlowControllerTest {
	static User testUser , firstUser;
    static Id profId;
    static Group gr ;
    static  GroupMember gm ;
    static{
        //Create a user with admin profile
        profId =TestFactoryDefaults.getProfileAdminId();
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            gr = (Group)TestFactory.createSObject(new Group(Name='group1'), 'TestFactoryDefaults.GroupDefaults',true);
       
            firstUser = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true), 'TestFactoryDefaults.UserDefaults',true);
            gm = (GroupMember)TestFactory.createSObject(new GroupMember(UserOrGroupId = firstUser.Id , GroupId = gr.Id), 'TestFactoryDefaults.GroupMemberDefaults',true);
            }
    } 

    @IsTest
    public static void  getUsersbyIdsTest() {
        System.runAs(testUser) {
	    	Test.startTest();
            Map<Id, SObject>  sobjMap = ApprovalsFlowController.getUsersbyIds(new List<String>{firstUser.Id});
            Test.stopTest();
            System.assertEquals(sobjMap.size() > 0  , true); 
         }
    }
    
        @IsTest
    public static void  getUsersbyIdsExceptionCaseTest() {
        System.runAs(testUser) {
	    	Test.startTest();
             try{
        	Map<Id, SObject>  sobjMap = ApprovalsFlowController.getUsersbyIds(new List<String>{''});
                }
                catch (AuraHandledException ex)
                {
					System.assertEquals(ex.getMessage(), 'Script-thrown exception');
				}
            Test.stopTest();
         }
    }
    @IsTest
    public static void  getGroupMembersByIdTest() {
        System.runAs(testUser) {
	    	Test.startTest();
        	List<User>  users  = ApprovalsFlowController.getGroupMembersById(gr.Id) ;
            Test.stopTest();
            System.assertEquals(users.size() > 0 , true); 
         }
    }
        @IsTest
    public static void  getGroupMembersByIdExceptionCaseTest() {
        System.runAs(testUser) {
	    	Test.startTest();
          	try{
        	List<User>  users  = ApprovalsFlowController.getGroupMembersById('') ;
                }
                catch (AuraHandledException ex)
                {
					System.assertEquals(ex.getMessage(), 'Script-thrown exception');
				}
            Test.stopTest();
         }
    }
}