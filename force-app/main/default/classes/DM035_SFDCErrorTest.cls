/**
 * @author D&A TECHNOLOGIES
 * @date 16 Avril 2026 (IMA)
 * @description Test class for DM035_SFDCError
 */
@isTest
public with sharing class DM035_SFDCErrorTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserDM035', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : getAll — retourne une liste non nulle
    // -------------------------------------------------------
    @IsTest
    public static void getAllReturnsNotNullTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<SFDCError__c> result = DM035_SFDCError.getAll();
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.debug('>>> getAll() size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 2 : getAll — liste vide si aucun enregistrement inséré
    // -------------------------------------------------------
    @IsTest
    public static void getAllWithNoDataTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<SFDCError__c> result = DM035_SFDCError.getAll();
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.assertEquals(0, result.size());
            System.debug('>>> getAll() sans données — size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 3 : getAll — retourne bien l'enregistrement inséré
    // SFDCError__c est un objet custom — DML autorisé en test
    // -------------------------------------------------------
    @IsTest
    public static void getAllWithInsertedDataTest() {
        SFDCError__c err = new SFDCError__c();
        insert err;

        System.runAs(testUser) {
            Test.startTest();
            List<SFDCError__c> result = DM035_SFDCError.getAll();
            Test.stopTest();

            System.assertNotEquals(null, result);
            System.assertEquals(true, result.size() >= 1);
            System.debug('>>> getAll() avec données — size : ' + result.size());
        }
    }
}