/**
 * @author D&A TECHNOLOGIES
 * @date 16 Avril 2026 (IMA)
 * @description Test class for DM036_CostCenter
 */
@isTest
public with sharing class DM036_CostCenterTest {
    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserDM036', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : getListByIds avec null — retourne liste vide
    // -------------------------------------------------------
    @IsTest
    public static void getListByIdsNullTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<CostCenter__c> result = DM036_CostCenter.getListByIds(null);
            Test.stopTest();
            System.assertNotEquals(null, result);
            System.assertEquals(0, result.size());
            System.debug('>>> getListByIds(null) size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 2 : getListByIds avec set vide — retourne liste vide
    // -------------------------------------------------------
    @IsTest
    public static void getListByIdsEmptySetTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<CostCenter__c> result = DM036_CostCenter.getListByIds(new Set<Id>());
            Test.stopTest();
            System.assertNotEquals(null, result);
            System.assertEquals(0, result.size());
            System.debug('>>> getListByIds(emptySet) size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 3 : getListByIds avec IDs valides — retourne les enregistrements
    // -------------------------------------------------------
    @IsTest
    public static void getListByIdsValidIdsTest() {
        System.runAs(testUser) {
            CostCenter__c cc1 = new CostCenter__c();
            CostCenter__c cc2 = new CostCenter__c();
            insert new List<CostCenter__c>{ cc1, cc2 };

            Set<Id> ids = new Set<Id>{ cc1.Id, cc2.Id };

            Test.startTest();
            List<CostCenter__c> result = DM036_CostCenter.getListByIds(ids);
            Test.stopTest();
            System.assertNotEquals(null, result);
            System.assertEquals(2, result.size());
            System.debug('>>> getListByIds(validIds) size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 4 : getListByIds avec ID inexistant — retourne liste vide
    // -------------------------------------------------------
    @IsTest
    public static void getListByIdsUnknownIdTest() {
        System.runAs(testUser) {
            CostCenter__c cc = new CostCenter__c();
            insert cc;
            Id realId = cc.Id;
            delete cc;

            Set<Id> ids = new Set<Id>{ realId };

            Test.startTest();
            List<CostCenter__c> result = DM036_CostCenter.getListByIds(ids);
            Test.stopTest();
            System.assertNotEquals(null, result);
            System.assertEquals(0, result.size());
            System.debug('>>> getListByIds(unknownId) size : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 5 : getListByIds avec un seul ID valide — retourne 1 enregistrement
    // -------------------------------------------------------
    @IsTest
    public static void getListByIdsSingleIdTest() {
        System.runAs(testUser) {
            CostCenter__c cc = new CostCenter__c();
            insert cc;

            Set<Id> ids = new Set<Id>{ cc.Id };

            Test.startTest();
            List<CostCenter__c> result = DM036_CostCenter.getListByIds(ids);
            Test.stopTest();
            System.assertNotEquals(null, result);
            System.assertEquals(1, result.size());
            System.assertEquals(cc.Id, result[0].Id);
            System.debug('>>> getListByIds(singleId) size : ' + result.size());
        }
    }
}