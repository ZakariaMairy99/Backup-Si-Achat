/**
 * @author D&A TECHNOLOGIES
 * @date 14 Avril 2026 (IMA)
 * @description Test class for WR003_EmailSentRequest wrapper class
 */
@isTest
public with sharing class WR003_EmailSentRequestTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserWR003', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : Vérifie que tous les champs sont null par défaut
    // -------------------------------------------------------
    @IsTest
    public static void defaultValuesTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR003_EmailSentRequest wrapper = new WR003_EmailSentRequest();
            Test.stopTest();

            System.assertEquals(null, wrapper.recordId);
            System.assertEquals(null, wrapper.typeNotification);
            System.assertEquals(null, wrapper.countryCode);
            System.assertEquals(null, wrapper.sObjectName);
            System.assertEquals(null, wrapper.ownerUserId);
            System.assertEquals(null, wrapper.templateName);
            System.assertEquals(null, wrapper.ccEmails);
            System.assertEquals(null, wrapper.bccEmails);
            System.assertEquals(null, wrapper.adressEmailsToSend);
            System.assertEquals(null, wrapper.recipientEmails);
            System.assertEquals(null, wrapper.recipientUsersApiName);
            System.assertEquals(null, wrapper.recipientEmailsApiNameFromObj);
            System.debug('>>> wrapper par défaut : ' + wrapper);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : Affecte et lit les champs InvocableVariable
    // -------------------------------------------------------
    @IsTest
    public static void setInvocableFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR003_EmailSentRequest wrapper = new WR003_EmailSentRequest();
            wrapper.recordId         = UserInfo.getUserId();
            wrapper.typeNotification = 'NOTIFICATION_DA';
            wrapper.countryCode      = 'MA';
            Test.stopTest();

            System.assertEquals(UserInfo.getUserId(), wrapper.recordId);
            System.assertEquals('NOTIFICATION_DA',   wrapper.typeNotification);
            System.assertEquals('MA',                wrapper.countryCode);
            System.debug('>>> champs invocable : ' + wrapper.typeNotification);
        }
    }

    // -------------------------------------------------------
    // TEST 3 : Affecte et lit les champs standard
    // -------------------------------------------------------
    @IsTest
    public static void setStandardFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR003_EmailSentRequest wrapper = new WR003_EmailSentRequest();
            wrapper.sObjectName  = 'PurchaseOrder__c';
            wrapper.ownerUserId  = UserInfo.getUserId();
            wrapper.templateName = 'TEMPLATE_DA_VALIDATION';
            Test.stopTest();

            System.assertEquals('PurchaseOrder__c',       wrapper.sObjectName);
            System.assertEquals(UserInfo.getUserId(),      wrapper.ownerUserId);
            System.assertEquals('TEMPLATE_DA_VALIDATION', wrapper.templateName);
            System.debug('>>> champs standard : ' + wrapper.sObjectName);
        }
    }

    // -------------------------------------------------------
    // TEST 4 : Affecte et lit les champs Set<String>
    // -------------------------------------------------------
    @IsTest
    public static void setEmailSetsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR003_EmailSentRequest wrapper = new WR003_EmailSentRequest();
            wrapper.ccEmails                      = new Set<String>{'cc1@test.com', 'cc2@test.com'};
            wrapper.bccEmails                     = new Set<String>{'bcc1@test.com'};
            wrapper.adressEmailsToSend            = new Set<String>{'send1@test.com'};
            wrapper.recipientEmails               = new Set<String>{'recip1@test.com'};
            wrapper.recipientUsersApiName         = new Set<String>{'User1', 'User2'};
            wrapper.recipientEmailsApiNameFromObj = new Set<String>{'Email__c'};
            Test.stopTest();

            System.assertEquals(2, wrapper.ccEmails.size());
            System.assertEquals(1, wrapper.bccEmails.size());
            System.assertEquals(1, wrapper.adressEmailsToSend.size());
            System.assertEquals(1, wrapper.recipientEmails.size());
            System.assertEquals(2, wrapper.recipientUsersApiName.size());
            System.assertEquals(1, wrapper.recipientEmailsApiNameFromObj.size());
            System.debug('>>> ccEmails : ' + wrapper.ccEmails);
        }
    }

    // -------------------------------------------------------
    // TEST 5 : Plusieurs instances sont indépendantes
    // -------------------------------------------------------
    @IsTest
    public static void multipleInstancesTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR003_EmailSentRequest wrapper1 = new WR003_EmailSentRequest();
            wrapper1.typeNotification = 'TYPE_A';
            wrapper1.countryCode      = 'MA';

            WR003_EmailSentRequest wrapper2 = new WR003_EmailSentRequest();
            wrapper2.typeNotification = 'TYPE_B';
            wrapper2.countryCode      = 'FR';
            Test.stopTest();

            System.assertEquals('TYPE_A', wrapper1.typeNotification);
            System.assertEquals('MA',     wrapper1.countryCode);
            System.assertEquals('TYPE_B', wrapper2.typeNotification);
            System.assertEquals('FR',     wrapper2.countryCode);
            System.debug('>>> wrapper1 : ' + wrapper1.typeNotification + ' | wrapper2 : ' + wrapper2.typeNotification);
        }
    }
}