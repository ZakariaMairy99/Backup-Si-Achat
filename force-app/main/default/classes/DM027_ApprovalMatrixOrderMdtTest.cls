/**
 * @author D&A TECHNOLOGIES
 * @date 16 Avril 2026 (IMA)
 * @description Test class for DM027_ApprovalMatrixOrderMdt
 */
@isTest
public with sharing class DM027_ApprovalMatrixOrderMdtTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserDM027', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : getAllByFilter sans filtre — retourne tous les enregistrements
    // -------------------------------------------------------
    @IsTest
    public static void getAllByFilterNoFilterTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<Approval_Matrix_Order__mdt> result = DM027_ApprovalMatrixOrderMdt.getAllByFilter(null);
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.debug('>>> getAllByFilter(null) size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 2 : getAllByFilter avec filtre vide — retourne tous les enregistrements
    // -------------------------------------------------------
    @IsTest
    public static void getAllByFilterEmptyFilterTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<Approval_Matrix_Order__mdt> result = DM027_ApprovalMatrixOrderMdt.getAllByFilter('');
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.debug('>>> getAllByFilter(\'\') size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 3 : getAllByFilter avec filtre sur DeveloperName
    // Les Custom Metadata existent déjà dans l'org — pas besoin de DML
    // -------------------------------------------------------
    @IsTest
    public static void getAllByFilterWithFilterTest() {
        System.runAs(testUser) {
            List<Approval_Matrix_Order__mdt> allRecords = DM027_ApprovalMatrixOrderMdt.getAllByFilter(null);

            if(allRecords.size() > 0) {
                String devName = allRecords[0].DeveloperName;
                Test.startTest();
                List<Approval_Matrix_Order__mdt> result = DM027_ApprovalMatrixOrderMdt.getAllByFilter('DeveloperName = \'' + devName + '\'');
                Test.stopTest();

                System.assertEquals(1, result.size());
                System.assertEquals(devName, result[0].DeveloperName);
                System.debug('>>> getAllByFilter with filter size : ' + result.size());
            } else {
                Test.startTest();
                List<Approval_Matrix_Order__mdt> result = DM027_ApprovalMatrixOrderMdt.getAllByFilter('DeveloperName = \'INEXISTANT\'');
                Test.stopTest();

                System.assertEquals(0, result.size());
                System.debug('>>> Aucun enregistrement MDT dans l\'org');
            }
        }
    }
}