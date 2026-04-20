/**
 * @author D&A TECHNOLOGIES
 * @date 16 Avril 2026 (IMA)
 * @description Test class for DM034_CurrencyType
 */
@isTest
public with sharing class DM034_CurrencyTypeTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserDM034', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : getListActiveCurrencies — retourne une liste non nulle
    // -------------------------------------------------------
    @IsTest
    public static void getListActiveCurrenciesNotNullTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<CurrencyType> result = DM034_CurrencyType.getListActiveCurrencies();
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.debug('>>> getListActiveCurrencies() size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 2 : getListActiveCurrencies — tous les résultats ont IsActive = true
    // CurrencyType est un objet standard de l'org — pas de DML possible
    // -------------------------------------------------------
    @IsTest
    public static void getListActiveCurrenciesOnlyActiveTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<CurrencyType> result = DM034_CurrencyType.getListActiveCurrencies();
            Test.stopTest();

            System.assertNotEquals(null, result);
            for (CurrencyType ct : result) {
                System.assertEquals(true, ct.IsActive, 'Toutes les devises retournées doivent être actives');
            }
            System.debug('>>> getListActiveCurrencies() — IsActive check OK sur ' + result.size() + ' enregistrement(s)');
        }
    }
}