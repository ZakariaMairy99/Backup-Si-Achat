/**
 * @author D&A TECHNOLOGIES
 * @date Création 

 * @description
 */

@isTest
public class DM021_PermissionSetAssignmentTest {
	
    static User testUser;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
   @IsTest
    public static void  getListByPerSetIdAndAssigneeIdTest() {
       	System.runAs(testUser){
            PermissionSet ps = new PermissionSet(Label = 'mockPs', Name = 'mockPs');
            insert ps;
            PermissionSetAssignment psa = new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = ps.Id);
            insert psa;

       	    Test.startTest();	
       	        List<PermissionSetAssignment> permissionSetList = DM021_PermissionSetAssignment.getListByPerSetIdAndAssigneeId(psa.PermissionSetId,new Set<ID>{psa.AssigneeId});
                System.assertEquals(permissionSetList.size(), 1);
       	    Test.stopTest();
        } 
    }
}