/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description EM010_User test class
*/
@isTest
public class EM010_UserTest {
	static User testUser;
    static Id profId;
    static Group gr;
    static User firstUser;
    static GroupMember gm;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        profId =TestFactoryDefaults.getProfileAdminId();
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
         System.runAs(testUser) {
            gr = (Group)TestFactory.createSObject(new Group(Name='groupForTest'), 'TestFactoryDefaults.GroupDefaults',true);
		   firstUser = (User)TestFactory.createSObject(new User(LastName='UserForTest',ProfileId = profId,Country__c='GA',IsActive=true), 'TestFactoryDefaults.UserDefaults',true);
           gm = (GroupMember)TestFactory.createSObject(new GroupMember(UserOrGroupId = firstUser.Id , GroupId = gr.Id), 'TestFactoryDefaults.GroupMemberDefaults',true);
         } } 
    @IsTest
    public static void getMapByIds() {
        System.runAs(testUser) {
	    	Test.startTest();
            Map<Id, User> userMap = EM010_User.getMapByIds(new Set<Id>{firstUser.Id});
            Test.stopTest();
            System.assertEquals(userMap.size(), 1); 
         }
    }
    @IsTest
    public static void getListByIds() {
        System.runAs(testUser) {
	    	Test.startTest();
            List<User> userList = EM010_User.getListByIds(new Set<Id>{firstUser.Id});
            Test.stopTest();
            System.assertEquals(userList.size(), 1); 
         }
    }
        
    @IsTest
    public static void  getListByGroupIdTest() {
        System.runAs(testUser) {
	    	Test.startTest();
        	List<User> usList = EM010_User.getListByGroupId(gm.GroupId);
            Test.stopTest();
            System.assertEquals(usList.size(), 1); 
         }
    }
    
    
}