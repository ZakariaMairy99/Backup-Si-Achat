/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification 08/09/2020 by ANISS MBARKI
 * @description
 */
@isTest
public class DM013_AbsenceTest {
	
    static User testUser;
    static Absence__c abs;
    static{
        //Create a user with admin profile
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            abs = (Absence__c)TestFactory.createSObject(new Absence__c(User__c=UserInfo.getUserId(),StartDate__c = System.today()+1), 'TestFactoryDefaults.AbsenceDefaults',true);
        }
    }
    
    @IsTest
    public static void  getPlannedAndInProgressAbsencesByCurrUserIdTest() {
        System.runAs(testUser){
	    	Test.startTest();
        	    List<Absence__c> abList = DM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId(UserInfo.getUserId());
                System.assertEquals(abList.size(), 1); 
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void  insertAbsencesTest() {
        System.runAs(testUser){
            Absence__c newAbs = new Absence__c(User__c=UserInfo.getUserId(),StartDate__c = System.today());
	    	//test insertAbsencesTest as an administrator user 
	    	Test.startTest();
        		DM013_Absence.insertAbsences(new List<Absence__c>{newAbs});
            Test.stopTest();
            //car on a deja creer une absence dans le static block 
            System.assertEquals(EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId().size(), 2);
         }
    }
    
    @IsTest
    public static void  updateAbsencesTest() {
       //update startDate from "System.today()+1" to "System.today()+2"
        abs.StartDate__c =  System.today()+2;
        System.runAs(testUser){
	    	Test.startTest();
        		DM013_Absence.updateAbsences(new List<Absence__c>{abs});
            Test.stopTest();
            //checking if the StartDate__c value has been updated
            System.assertEquals( System.today()+2 , EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId().get(0).StartDate__c); 
         }
    }
    
    @IsTest
    public static void  deleteAbsencesTest() {
        System.runAs(testUser){
            //on a deja creer une absence dans le static
	    	Test.startTest();
        		DM013_Absence.deleteAbsences(new List<Absence__c>{abs});
            Test.stopTest();
            //check the abs is deleted and the list size is 0
            System.assertEquals(EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId().size() ,0 ); 
         }
    }
       
    @IsTest
    public static void  getQueryBatchAbsencesTest() {
        System.runAs(testUser){
	    	Test.startTest();
        		String query = DM013_Absence.getQueryBatchAbsences();
                System.assert(query != ''); 
            Test.stopTest();
         }
    }
    
    
}