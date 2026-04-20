/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description CustomLookUpController test class
*/
@IsTest
public class CustomLookUpControllerTest {
    static User testUser;
    static Account acc ;
    static Group grp ;
    static GroupMember groupeMember;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            acc = (Account)TestFactory.createSObject(new Account(Name ='test'), 'TestFactoryDefaults.AccountDefaults',true);
            grp = (Group)TestFactory.createSObject(new Group(Name='group1'), 'TestFactoryDefaults.GroupDefaults',true);
            groupeMember = (GroupMember)TestFactory.createSObject(new GroupMember(GroupId = grp.Id, UserOrGroupId = testUser.Id), true);
        }
    }
    
    @IsTest
    public static void  fetchLookUpValuesTest() {
        
        System.runAs(testUser) {
            Test.startTest();
            List < sObject > result = CustomLookUpController.fetchLookUpValues('test' , 'Account' ,'Name','Name = \'test\'' );
            List < sObject > resultGroup = CustomLookUpController.fetchLookUpValues('group1' , 'Group' ,'Name','' );
            Test.stopTest();
            System.assertEquals(result.size() , 1); 
        }
    }
    
}