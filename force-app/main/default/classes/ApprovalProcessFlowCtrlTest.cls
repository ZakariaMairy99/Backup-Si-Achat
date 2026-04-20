/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description ApprovalProcessFlowCtrl test class
 */
@IsTest
public class ApprovalProcessFlowCtrlTest {
	    static User testUser , user2 , user3 , user4 ;
        static Id profId;
     	static Account acc;
        static ApprovalMatrixParameter__c accountAppMatx ,  accountAppMatx2 , accountAppMatx3 , accountAppMatx4 ; 
		static Group gr ;
    

    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        profId =TestFactoryDefaults.getProfileAdminId();
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
        
        user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);
		user3 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test2', FirstName ='TEST2'  ), 'TestFactoryDefaults.UserDefaults',true);
       	user4 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test3', FirstName ='TEST3'), 'TestFactoryDefaults.UserDefaults',true);
       
        acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
        
        accountAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , Approval__c=user2.Id ,
           		  IsObservator__c=true,	DelegatedUser__c=user2.Id,Role__c ='Achat' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            
        accountappMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA', Approval__c=testUser.Id,
                             IsObservator__c=true , Role__c ='PDG' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
        
       	accountAppMatx3 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , Approval__c=user4.Id,
               DelegatedUser__c=testUser.Id, Role__c ='Propriétaire du budget' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true); 
        
        accountAppMatx4 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , Approval__c=testUser.Id,
                                         IsObservator__c=true , Role__c ='DAF' ), 'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true); 
 		
        gr = (Group)TestFactory.createSObject(new Group(Name='group1'), 'TestFactoryDefaults.GroupDefaults', true);

        }
    } 
    
       @IsTest
    public static void  getApprovalStepsJsonTest() {
        //set up test data
        System.runAs(testUser) {
	    	Test.startTest();
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submit');
        	 WR001_GetApprovalMatrix res = ApprovalProcessFlowCtrl.getApprovalStepsJson(acc.Id);
            Test.stopTest();
            System.assertEquals(res != null , true); 
         }
    }
          @IsTest
    public static void  getPhotoUrlTest() {
        //set up test data
        System.runAs(testUser) {
	    	Test.startTest();
        	 User user = ApprovalProcessFlowCtrl.getPhotoUrl(user2.Id);
            Test.stopTest();
            System.assertEquals(user != null , true); 
         }
    }
     @IsTest
    public static void  getgroupsIdTest() {
        System.runAs(testUser) {
	    	Test.startTest();
        	List<Group> groups = ApprovalProcessFlowCtrl.getgroupsId();
            Test.stopTest();
            System.assertEquals(groups != null , true); 
         }
    }
         @IsTest
    public static void  getUserGroupInfoTest() {
        System.runAs(testUser) {
	    	Test.startTest();
        	List<GroupMember> grouMembers = ApprovalProcessFlowCtrl.getUserGroupInfo(gr.Id);
            Test.stopTest();
            System.assertEquals(grouMembers != null , true); 
         }
    }
}