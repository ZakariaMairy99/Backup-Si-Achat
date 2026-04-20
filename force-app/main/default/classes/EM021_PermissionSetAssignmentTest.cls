/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class EM021_PermissionSetAssignmentTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
   @IsTest
    public static void  getMapPerSetAssByUsrIdTest() {
        System.runAs(testUser){
            PermissionSet ps = new PermissionSet(Label = 'mockPs', Name = 'mockPs');
            insert ps;
            PermissionSetAssignment psa = new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = ps.Id);
            insert psa;

       	    Test.startTest();	
               Map<Id,PermissionSetAssignment> permissionMap = EM021_PermissionSetAssignment.getMapPerSetAssByUsrId(psa.PermissionSetId,new Set<ID>{psa.AssigneeId});
                System.assertEquals(permissionMap.size(), 1);
       	    Test.stopTest();
        } 
    }
}