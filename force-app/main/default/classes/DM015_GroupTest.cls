/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification 08/09/2020 by D&A TECHNOLOGIES
 * @description
 */

@isTest
public class DM015_GroupTest {
    static User testUser;
    static Group gr ;
    static GroupMember groupeMember;

    static{
    	//Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        gr = (Group)TestFactory.createSObject(new Group(Name='group1'), 'TestFactoryDefaults.GroupDefaults',true);
        groupeMember = (GroupMember)TestFactory.createSObject(new GroupMember(GroupId = gr.Id, UserOrGroupId = testUser.Id), true);

    }
    
    @isTest
    public static void getListByIdsTest(){
        System.runAs(testUser) {
		    Test.startTest();
    	        List<Group> res = DM015_Group.getListByIds(new Set<ID>{gr.Id});
            Test.stopTest();
            System.assert(res.size() > 0);
        }
    }
    
    @isTest
    public static void getMapBySearchKeyAndUsersCountries(){
        System.runAs(testUser) {
		    Test.startTest();
            Map<Id, String> res = DM015_Group.getMapBySearchKeyAndUsersCountries('gr', new Set<String>{testUser.Country__c});
            Test.stopTest();
            System.assert(res.size() > 0);
        }
    }
    
    @isTest
    public static void getListGroupMembersByGroupIdsTest(){
        System.runAs(testUser) {
		    Test.startTest();
    	        List<GroupMember> res = DM015_Group.getListGroupMembersByGroupIds(new Set<ID>{gr.Id});
            Test.stopTest();
            System.assert(res.size() > 0);
        }
    }
}