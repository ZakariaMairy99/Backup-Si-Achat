/**
 * @author D&A TECHNOLOGIES
 * @date 16 Avril 2026 (IMA)
 * @description Test class for DM031_HoldbackMdt
 */
@isTest
public with sharing class DM031_HoldbackMdtTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserDM031', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : getAll — retourne une liste non nulle
    // -------------------------------------------------------
    @IsTest
    public static void getAllReturnsListTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<HoldbackSettings__mdt> result = DM031_HoldbackMdt.getAll();
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.debug('>>> getAll() size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 2 : getAll — résultat est bien une List<HoldbackSettings__mdt>
    // Les Custom Metadata existent déjà dans l'org — pas de DML nécessaire
    // -------------------------------------------------------
    @IsTest
    public static void getAllResultIsListTypeTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<HoldbackSettings__mdt> result = DM031_HoldbackMdt.getAll();
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.assertEquals(true, result instanceof List<HoldbackSettings__mdt>);
            System.debug('>>> getAll() instanceof check OK — size : ' + result.size());
        }
    }
}