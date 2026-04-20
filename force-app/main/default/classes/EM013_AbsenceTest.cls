/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification 
 * @description
 */
@isTest
public with sharing class EM013_AbsenceTest {
    static User testUser;
    static Absence__c abs;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            abs = (Absence__c)TestFactory.createSObject(new Absence__c(User__c=UserInfo.getUserId(),StartDate__c = System.today()+1), 'TestFactoryDefaults.AbsenceDefaults',true);
        }
    }

    @IsTest
    public static void  getPlannedAndInProgressAbsencesByCurrUserIdTest() {
        System.runAs(testUser){
            List<Absence__c> abList = EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId();
            System.assertEquals(abList.size(), 1); 
        }
    }

    @IsTest
    public static void  insertAbsencesTest() {
        System.runAs(testUser){
            Absence__c newAbs = new Absence__c(User__c=UserInfo.getUserId(),StartDate__c = System.today());
	    	//test insertAbsencesTest as an administrator user 
	    	Test.startTest();
        		EM013_Absence.insertAbsences(new List<Absence__c>{newAbs});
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
        		EM013_Absence.updateAbsences(new List<Absence__c>{abs});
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
        		EM013_Absence.deleteAbsences(new List<Absence__c>{abs});
            Test.stopTest();
            //check the abs is deleted and the list size is 0
            System.assertEquals(EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId().size() ,0 ); 
         }
    }
       
    @IsTest
    public static void  getQueryBatchAbsencesTest() {
        System.runAs(testUser){
	    	Test.startTest();
        		String query = EM013_Absence.getQueryBatchAbsences();
            Test.stopTest();
			System.assert(query != ''); 
         }
    }
}