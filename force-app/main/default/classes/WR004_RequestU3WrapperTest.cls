/**
 * @author D&A TECHNOLOGIES
 * @date 14 Avril 2026 ( IMA)
 * @description Test class for WR004_RequestU3Wrapper wrapper class
 */
@isTest
public with sharing class WR004_RequestU3WrapperTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserWR004', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : Vérifie que fromDate est null par défaut
    // -------------------------------------------------------
    @IsTest
    public static void defaultValueTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR004_RequestU3Wrapper wrapper = new WR004_RequestU3Wrapper();
            Test.stopTest();

            System.assertEquals(null, wrapper.fromDate);
            System.debug('>>> fromDate par défaut : ' + wrapper.fromDate);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : Affecte et lit fromDate
    // -------------------------------------------------------
    @IsTest
    public static void setFromDateTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR004_RequestU3Wrapper wrapper = new WR004_RequestU3Wrapper();
            wrapper.fromDate = '2026-01-01';
            Test.stopTest();

            System.assertEquals('2026-01-01', wrapper.fromDate);
            System.debug('>>> fromDate : ' + wrapper.fromDate);
        }
    }

    // -------------------------------------------------------
    // TEST 3 : Mise à jour de fromDate après affectation
    // -------------------------------------------------------
    @IsTest
    public static void updateFromDateTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR004_RequestU3Wrapper wrapper = new WR004_RequestU3Wrapper();
            wrapper.fromDate = '2025-01-01';
            wrapper.fromDate = '2026-06-01';
            Test.stopTest();

            System.assertEquals('2026-06-01', wrapper.fromDate);
            System.debug('>>> fromDate mis à jour : ' + wrapper.fromDate);
        }
    }
}