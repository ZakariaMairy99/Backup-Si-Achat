/**
 * @author D&A TECHNOLOGIES
 * @date 14 Avril 2026 (IMA)
 * @description Test class for WR008_UploadFileWrapper wrapper class
 */
@isTest
public with sharing class WR008_UploadFileWrapperTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserWR008', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : Constructeur par défaut — tous les champs null
    // -------------------------------------------------------
    @IsTest
    public static void defaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR008_UploadFileWrapper wrapper = new WR008_UploadFileWrapper();
            Test.stopTest();

            System.assertEquals(null, wrapper.fileLabel);
            System.assertEquals(null, wrapper.finishUploadSuccessMessage);
            System.assertEquals(null, wrapper.alreadyUploaded);
            System.assertEquals(null, wrapper.contentDocumentId);
            System.assertEquals(null, wrapper.fieldAPIName);
            System.debug('>>> wrapper par défaut : ' + wrapper);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : Affecte et lit tous les champs
    // -------------------------------------------------------
    @IsTest
    public static void setAndGetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR008_UploadFileWrapper wrapper = new WR008_UploadFileWrapper();
            wrapper.fileLabel                   = 'Attestation RIB';
            wrapper.finishUploadSuccessMessage  = 'Fichier uploadé avec succès';
            wrapper.alreadyUploaded             = false;
            wrapper.contentDocumentId           = '069000000000001';
            wrapper.fieldAPIName                = 'RIB__c';
            Test.stopTest();

            System.assertEquals('Attestation RIB',             wrapper.fileLabel);
            System.assertEquals('Fichier uploadé avec succès', wrapper.finishUploadSuccessMessage);
            System.assertEquals(false,                         wrapper.alreadyUploaded);
            System.assertEquals('069000000000001',             wrapper.contentDocumentId);
            System.assertEquals('RIB__c',                      wrapper.fieldAPIName);
            System.debug('>>> wrapper rempli : ' + wrapper.fileLabel);
        }
    }

    // -------------------------------------------------------
    // TEST 3 : alreadyUploaded = true
    // -------------------------------------------------------
    @IsTest
    public static void alreadyUploadedTrueTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR008_UploadFileWrapper wrapper = new WR008_UploadFileWrapper();
            wrapper.fileLabel         = 'Kbis';
            wrapper.alreadyUploaded   = true;
            wrapper.contentDocumentId = '069000000000002';
            Test.stopTest();

            System.assertEquals(true,            wrapper.alreadyUploaded);
            System.assertEquals('069000000000002', wrapper.contentDocumentId);
            System.debug('>>> alreadyUploaded : ' + wrapper.alreadyUploaded);
        }
    }

    // -------------------------------------------------------
    // TEST 4 : Plusieurs instances indépendantes
    // -------------------------------------------------------
    @IsTest
    public static void multipleInstancesTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR008_UploadFileWrapper wrapper1 = new WR008_UploadFileWrapper();
            wrapper1.fileLabel       = 'Attestation RIB';
            wrapper1.alreadyUploaded = false;

            WR008_UploadFileWrapper wrapper2 = new WR008_UploadFileWrapper();
            wrapper2.fileLabel       = 'Kbis';
            wrapper2.alreadyUploaded = true;
            Test.stopTest();

            System.assertEquals('Attestation RIB', wrapper1.fileLabel);
            System.assertEquals(false,             wrapper1.alreadyUploaded);
            System.assertEquals('Kbis',            wrapper2.fileLabel);
            System.assertEquals(true,              wrapper2.alreadyUploaded);
            System.debug('>>> wrapper1 : ' + wrapper1.fileLabel + ' | wrapper2 : ' + wrapper2.fileLabel);
        }
    }
}