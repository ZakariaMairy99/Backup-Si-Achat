/**
 * @author D&A TECHNOLOGIES
 * @date 16 Avril 2026 (IMA)
 * @description Test class for DM038_SupplierEntity
 */
@isTest
public with sharing class DM038_SupplierEntityTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserDM038', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : getListByAccIds — retourne les SupplierEntity liées
    // -------------------------------------------------------
    @IsTest
    public static void getListByAccIdsFoundTest() {
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults', true);
            SupplierEntity__c suppEnt = (SupplierEntity__c)TestFactory.createSObject(
                new SupplierEntity__c(Supplier__c = acc.Id),
                'TestFactoryDefaults.SupplierEntityDefaults',
                true
            );

            Test.startTest();
            List<SupplierEntity__c> result = DM038_SupplierEntity.getListByAccIds(new Set<Id>{ acc.Id });
            Test.stopTest();

            System.assertEquals(1, result.size());
            System.assertEquals(acc.Id, result[0].Supplier__c);
            System.debug('>>> getListByAccIds result : ' + result);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : getListByAccIds — retourne liste vide si Id inconnu
    // -------------------------------------------------------
    @IsTest
    public static void getListByAccIdsNotFoundTest() {
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults', true);

            Test.startTest();
            List<SupplierEntity__c> result = DM038_SupplierEntity.getListByAccIds(new Set<Id>{ acc.Id });
            Test.stopTest();

            System.assertEquals(0, result.size());
            System.debug('>>> getListByAccIds not found : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 3 : getListByAccIds — retourne liste vide si Set null
    // -------------------------------------------------------
    @IsTest
    public static void getListByAccIdsNullTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<SupplierEntity__c> result = DM038_SupplierEntity.getListByAccIds(null);
            Test.stopTest();

            System.assertEquals(0, result.size());
            System.debug('>>> getListByAccIds(null) : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 4 : getListByAccIds — retourne liste vide si Set vide
    // -------------------------------------------------------
    @IsTest
    public static void getListByAccIdsEmptySetTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<SupplierEntity__c> result = DM038_SupplierEntity.getListByAccIds(new Set<Id>());
            Test.stopTest();

            System.assertEquals(0, result.size());
            System.debug('>>> getListByAccIds(empty) : ' + result.size());
        }
    }

    // -------------------------------------------------------
    // TEST 5 : getListByAccIds — plusieurs comptes
    // -------------------------------------------------------
    @IsTest
    public static void getListByAccIdsMultipleTest() {
        System.runAs(testUser) {
            Account acc1 = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults', true);
            Account acc2 = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults', true);

            SupplierEntity__c suppEnt1 = (SupplierEntity__c)TestFactory.createSObject(
                new SupplierEntity__c(Supplier__c = acc1.Id),
                'TestFactoryDefaults.SupplierEntityDefaults',
                true
            );
            SupplierEntity__c suppEnt2 = (SupplierEntity__c)TestFactory.createSObject(
                new SupplierEntity__c(Supplier__c = acc2.Id),
                'TestFactoryDefaults.SupplierEntityDefaults',
                true
            );

            Test.startTest();
            List<SupplierEntity__c> result = DM038_SupplierEntity.getListByAccIds(new Set<Id>{ acc1.Id, acc2.Id });
            Test.stopTest();

            System.assertEquals(2, result.size());
            System.debug('>>> getListByAccIds multiple : ' + result.size());
        }
    }
}