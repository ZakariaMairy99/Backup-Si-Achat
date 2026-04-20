/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @updated by D&A TECHNOLOGIES
 * @description DM010_User Test  class
 */
@isTest
public class DM010_UserTest {
    
    static User testUser , firstUser ;
    static Id profId ;
    static Group gr ;
    static GroupMember gm ;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        
        profId =TestFactoryDefaults.getProfileAdminId();
        
        gr = (Group)TestFactory.createSObject(new Group(Name='group1'), 'TestFactoryDefaults.GroupDefaults', true);
        
        firstUser = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true), 'TestFactoryDefaults.UserDefaults', true);
        
        gm = (GroupMember)TestFactory.createSObject(new GroupMember(UserOrGroupId = firstUser.Id , GroupId = gr.Id), 'TestFactoryDefaults.GroupMemberDefaults', true);
    } 
    
    @testSetup static void setup() {
        
    }
    
    @IsTest
    public static void  getListByIdsTest() {
        //set up test data
        Id usId = [SELECT Id FROM User LIMIT 1].Id;
        System.runAs(testUser) {
            Test.startTest();
            List<User> usList = DM010_User.getListByIds(new Set<ID>{usId});
            Test.stopTest();
            System.assertEquals(usList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByGroupIdTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> usList = DM010_User.getListByGroupId(gr.Id);
            Test.stopTest();
            System.assertEquals(usList.size(), 1); 
        }
    }
    
}