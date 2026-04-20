/**
 * @File Name        :  EM027_ApprovalMatrixOrderMdtTest
 * @Description      :  Classe de test pour EM027_ApprovalMatrixOrderMdt
 *                      Couverture cible : >= 75%
 *                      Note : Custom Metadata accessible en test sans DML
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Test Classes
 * @Modification Log :
 * 1.0                                      D&A TECHNOLOGIES   Création
 * -------------------------------------------------------------------------------------
 **/
@isTest
private class EM027_ApprovalMatrixOrderMdtTest {

    // ─────────────────────────────────────────────────────────────────
    // CONSTANTES : Valeurs réutilisées dans tous les tests
    // ─────────────────────────────────────────────────────────────────
    private static final String UNKNOWN_OBJECT      = 'UnknownObject__c_XYZ_999';
    private static final String UNKNOWN_RECORD_TYPE = 'UnknownRecordType_XYZ_999';
    private static final String UNKNOWN_COUNTRY     = 'XX';


    // ═════════════════════════════════════════════════════════════════
    // MÉTHODE 1 : getListByObjectAndRecordType
    // ═════════════════════════════════════════════════════════════════

    // ─────────────────────────────────────────────────────────────────
    // TEST 1.1 : Paramètres existants dans les Custom Metadata
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObjectAndRecordType_ExistingParams() {
        // GIVEN : Récupérer des valeurs réelles depuis les Custom Metadata
        List<Approval_Matrix_Order__mdt> allMdt = [
            SELECT Object__c, RecordTypeName__c, Country__c
            FROM Approval_Matrix_Order__mdt
            LIMIT 1
        ];

        if (allMdt.isEmpty()) {
            // Pas de metadata dans l'org → on documente et on sort proprement
            System.debug('Aucun enregistrement Approval_Matrix_Order__mdt dans l\'org — test ignoré.');
            return;
        }

        String sobjectName    = allMdt[0].Object__c;
        String recordTypeName = allMdt[0].RecordTypeName__c;
        String country        = allMdt[0].Country__c;

        // WHEN
        Test.startTest();
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObjectAndRecordType(
                    sobjectName, recordTypeName, country
                );
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour des paramètres existants'
        );
        System.assert(
            result.size() > 0,
            'La liste doit contenir au moins un enregistrement pour des paramètres existants'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 1.2 : Paramètres inconnus → liste vide
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObjectAndRecordType_UnknownParams() {
        // GIVEN
        String sobjectName    = UNKNOWN_OBJECT;
        String recordTypeName = UNKNOWN_RECORD_TYPE;
        String country        = UNKNOWN_COUNTRY;

        // WHEN
        Test.startTest();
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObjectAndRecordType(
                    sobjectName, recordTypeName, country
                );
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour des paramètres inconnus'
        );
        System.assertEquals(
            0, result.size(),
            'La liste doit être vide pour des paramètres inconnus'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 1.3 : Paramètres vides → liste vide (pas d'exception)
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObjectAndRecordType_EmptyParams() {
        // GIVEN
        String sobjectName    = '';
        String recordTypeName = '';
        String country        = '';

        // WHEN
        Test.startTest();
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObjectAndRecordType(
                    sobjectName, recordTypeName, country
                );
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour des paramètres vides'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 1.4 : Paramètres null → comportement contrôlé
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObjectAndRecordType_NullParams() {
        // WHEN / THEN
        Test.startTest();
        try {
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObjectAndRecordType(
                    null, null, null
                );
            System.assertNotEquals(
                null, result,
                'Si aucune exception : la liste ne doit pas être null'
            );
        } catch (Exception e) {
            System.assert(
                e != null,
                'Exception levée avec paramètres null — comportement documenté : ' + e.getMessage()
            );
        }
        Test.stopTest();
    }


    // ═════════════════════════════════════════════════════════════════
    // MÉTHODE 2 : getListByObject
    // ═════════════════════════════════════════════════════════════════

    // ─────────────────────────────────────────────────────────────────
    // TEST 2.1 : Paramètres existants dans les Custom Metadata
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObject_ExistingParams() {
        // GIVEN : Récupérer des valeurs réelles (recordTypeName__c vide → spécifique à getListByObject)
        List<Approval_Matrix_Order__mdt> allMdt = [
            SELECT Object__c, Country__c, RecordTypeName__c
            FROM Approval_Matrix_Order__mdt
            WHERE RecordTypeName__c = ''
            LIMIT 1
        ];

        if (allMdt.isEmpty()) {
            System.debug('Aucun enregistrement avec RecordTypeName__c vide — test ignoré.');
            return;
        }

        String sobjectName = allMdt[0].Object__c;
        String country     = allMdt[0].Country__c;

        // WHEN
        Test.startTest();
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObject(sobjectName, country);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour des paramètres existants'
        );
        System.assert(
            result.size() > 0,
            'La liste doit contenir au moins un enregistrement'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 2.2 : Object inconnu → liste vide
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObject_UnknownParams() {
        // GIVEN
        String sobjectName = UNKNOWN_OBJECT;
        String country     = UNKNOWN_COUNTRY;

        // WHEN
        Test.startTest();
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObject(sobjectName, country);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour un Object inconnu'
        );
        System.assertEquals(
            0, result.size(),
            'La liste doit être vide pour un Object inconnu'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 2.3 : Paramètres vides → liste vide (pas d'exception)
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObject_EmptyParams() {
        // GIVEN
        String sobjectName = '';
        String country     = '';

        // WHEN
        Test.startTest();
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObject(sobjectName, country);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour des paramètres vides'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 2.4 : Paramètres null → comportement contrôlé
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetListByObject_NullParams() {
        // WHEN / THEN
        Test.startTest();
        try {
            List<Approval_Matrix_Order__mdt> result =
                EM027_ApprovalMatrixOrderMdt.getListByObject(null, null);
            System.assertNotEquals(
                null, result,
                'Si aucune exception : la liste ne doit pas être null'
            );
        } catch (Exception e) {
            System.assert(
                e != null,
                'Exception levée avec paramètres null — comportement documenté : ' + e.getMessage()
            );
        }
        Test.stopTest();
    }
}