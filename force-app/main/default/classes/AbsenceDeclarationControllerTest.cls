/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class AbsenceDeclarationControllerTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 

    @IsTest
    public static void  getPlannedAndInProgressAbsencesByCurrUserIdTest() {
        System.runAs(testUser){
            TestFactory.createSObject(new Absence__c(StartDate__c = System.today()+1,User__c=UserInfo.getUserId()), 'TestFactoryDefaults.AbsenceDefaults',true);
            List<Absence__c> abList = AbsenceDeclarationController.getPlannedAndInProgressAbsencesByCurrUserId();
            System.assertEquals(abList.size(), 1); 
        }
    }
     
    @IsTest
    public static void  createAbsenceTest() {
        Absence__c abs = new Absence__c(User__c=UserInfo.getUserId(),StartDate__c = System.today()+1);
        System.runAs(testUser){
	    	Test.startTest();
                AbsenceDeclarationController.createAbsence(abs);
            Test.stopTest();
            System.assertEquals(EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId().size(), 1); 
         }
    }
     
    @IsTest
    public static void  createAbsenceErrorTest() {
        System.runAs(testUser){
            Absence__c absTest = (Absence__c) TestFactory.createSObject(new Absence__c(User__c=UserInfo.getUserId()), 'TestFactoryDefaults.AbsenceDefaults',true);
            Absence__c abs = new Absence__c();
            abs.DelegatedUser__c = absTest.Id;//id de type different de userId
	    	Test.startTest();
                try {
                    AbsenceDeclarationController.createAbsence(abs);
                    System.assert(false);
                } catch (Exception e) {
                    System.assert(true);
                }
            Test.stopTest();
         }
    }
    
    @IsTest
    public static void  updateAbsencesTest() {
       //set up test data
       System.runAs(testUser){
            Absence__c abs = (Absence__c) TestFactory.createSObject(new Absence__c(StartDate__c = System.today(),User__c=UserInfo.getUserId()),
                                                     'TestFactoryDefaults.AbsenceDefaults',true);
            abs.StartDate__c =  System.today()+1;
	    	//test insertAbsencesTest as an administrator user 
	    	Test.startTest();
                AbsenceDeclarationController.updateAbsence(abs);
            Test.stopTest();
            //checking if the StartDate__c value has been updated
            System.assertEquals(System.today()+1 ,EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId().get(0).StartDate__c ); 
         }
    }
    
    @IsTest
    public static void  updateAbsencesErrorTest() {
       System.runAs(testUser){
            Absence__c abs = new Absence__c(StartDate__c = System.today());    
            Test.startTest();
                try {
                    AbsenceDeclarationController.updateAbsence(abs);
                    System.assert(false);
                } catch (Exception e) {
                    System.assert(true);
                }
            Test.stopTest();
         }
    }

    @IsTest
    public static void  deleteAbsencesTest() {
        System.runAs(testUser){
            //create absence
            Absence__c abs = (Absence__c) TestFactory.createSObject(new Absence__c(StartDate__c = System.today()+1,User__c=UserInfo.getUserId()),
                                                     'TestFactoryDefaults.AbsenceDefaults',true);
	    	Test.startTest();
                AbsenceDeclarationController.deleteAbsence(abs);
                //check the abs is deleted and the list size is 0
                System.assertEquals(EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId().size() ,0 ); 
            Test.stopTest();
         }
    }

    @IsTest
    public static void  deleteAbsencesErrorTest() {
       System.runAs(testUser){
            Absence__c abs = new Absence__c(StartDate__c = System.today());    
            Test.startTest();
                try {
                    //error car on essaye de supprimer une absence qui n'a pas été créé
                    AbsenceDeclarationController.deleteAbsence(abs);
                    System.assert(false);
                } catch (Exception e) {
                    System.assert(true);
                }
            Test.stopTest();
         }
    }

    @IsTest
    public static void  getUserOrGrpByIdTest() {
        System.runAs(testUser){
	    	Test.startTest();
            List<User> usersTest= (List<User>) AbsenceDeclarationController.getUserOrGrpById(UserInfo.getUserId(),'User');
            Test.stopTest();
            System.assertEquals(usersTest.get(0).Id ,UserInfo.getUserId() ); 
         }
    }
    
    @IsTest
    static void getLoggedInUsersTest(){
        System.runAs(testUser) {
            Test.startTest();
            User  user = AbsenceDeclarationController.getLoggedInUser();
            System.assertEquals(user != null ,true);           
            Test.stopTest();
            
        }
    }
}