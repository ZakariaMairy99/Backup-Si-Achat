/**
 * @author D&A TECHNOLOGIES
 * @date 2026
 * @description Test class for WR002_GetSfdcError wrapper class
 */
@isTest
public with sharing class WR002_GetSfdcErrorTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserWR002', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : Vérifie que les champs sont null par défaut
    // -------------------------------------------------------
    @IsTest
    public static void defaultValuesTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR002_GetSfdcError wrapper = new WR002_GetSfdcError();
            Test.stopTest();

            System.assertEquals(null, wrapper.recordId);
            System.assertEquals(null, wrapper.action);
            System.assertEquals(null, wrapper.className);
            System.assertEquals(null, wrapper.msgError);
            System.debug('>>> wrapper par défaut : ' + wrapper);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : Affecte et lit les valeurs des champs
    // -------------------------------------------------------
    @IsTest
    public static void setAndGetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR002_GetSfdcError wrapper = new WR002_GetSfdcError();
            wrapper.recordId  = UserInfo.getUserId();
            wrapper.action    = 'INSERT';
            wrapper.className = 'SM001_CreateBonCommande';
            wrapper.msgError  = 'Erreur lors de la création du bon de commande';
            Test.stopTest();

            System.assertEquals(UserInfo.getUserId(),                    wrapper.recordId);
            System.assertEquals('INSERT',                                wrapper.action);
            System.assertEquals('SM001_CreateBonCommande',               wrapper.className);
            System.assertEquals('Erreur lors de la création du bon de commande', wrapper.msgError);
            System.debug('>>> wrapper rempli : ' + wrapper);
        }
    }

    // -------------------------------------------------------
    // TEST 3 : Plusieurs instances sont indépendantes
    // -------------------------------------------------------
    @IsTest
    public static void multipleInstancesTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR002_GetSfdcError wrapper1 = new WR002_GetSfdcError();
            wrapper1.action    = 'INSERT';
            wrapper1.className = 'ClasseA';

            WR002_GetSfdcError wrapper2 = new WR002_GetSfdcError();
            wrapper2.action    = 'UPDATE';
            wrapper2.className = 'ClasseB';
            Test.stopTest();

            System.assertEquals('INSERT',  wrapper1.action);
            System.assertEquals('ClasseA', wrapper1.className);
            System.assertEquals('UPDATE',  wrapper2.action);
            System.assertEquals('ClasseB', wrapper2.className);
            System.debug('>>> wrapper1 : ' + wrapper1.action + ' | wrapper2 : ' + wrapper2.action);
        }
    }

    // -------------------------------------------------------
    // TEST 4 : Mise à jour d'un champ après affectation
    // -------------------------------------------------------
    @IsTest
    public static void updateFieldTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR002_GetSfdcError wrapper = new WR002_GetSfdcError();
            wrapper.msgError = 'Première erreur';
            wrapper.msgError = 'Erreur mise à jour';
            Test.stopTest();

            System.assertEquals('Erreur mise à jour', wrapper.msgError);
            System.debug('>>> msgError mis à jour : ' + wrapper.msgError);
        }
    }
}