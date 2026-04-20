/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 */
@isTest
public with sharing class SM011_ManageErrorTest {

    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    @IsTest
    public static void  createErrorRecordTest() {
        List<WR002_GetSfdcError> listSfdcErr = new List<WR002_GetSfdcError>();
        WR002_GetSfdcError err = new WR002_GetSfdcError();
        err.action='test in Test class ';
        err.recordId=testUser.Id;
        err.className='SM011_ManageErrorTest';
        err.msgError='test error';
        listSfdcErr.add(err);
        System.runAs(testUser) {
	    	Test.startTest();
        	    SM011_ManageError.createErrorRecord(listSfdcErr);
            Test.stopTest();
            List<SFDCError__c> errorsInserted = EM035_SFDCError.getAll();
            System.assertEquals(errorsInserted.size(), 1); 
        }
    }
}