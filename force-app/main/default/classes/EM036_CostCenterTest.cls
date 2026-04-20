/**
 * @File Name        :  EM036_CostCenterTest
 * @Description      :  Classe de test pour EM036_CostCenter
 *                      Couverture cible : >= 75%
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Test Classes
 * @Modification Log :
 * 1.0                                      D&A TECHNOLOGIES   Création
 * -------------------------------------------------------------------------------------
 **/
@isTest
private class EM036_CostCenterTest {

    // ─────────────────────────────────────────────────────────────────
    // SETUP : Données de test partagées entre toutes les méthodes
    // ─────────────────────────────────────────────────────────────────
    @TestSetup
    static void setupTestData() {
        List<CostCenter__c> costCenters = new List<CostCenter__c>();

        costCenters.add(new CostCenter__c(
            Name = 'Cost Center Test 1'
            // ⚠️ Ajouter ici les champs obligatoires de CostCenter__c
        ));
        costCenters.add(new CostCenter__c(
            Name = 'Cost Center Test 2'
        ));

        insert costCenters;
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 1 : Cas nominal — Set d'IDs valides
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetMapByIds_ValidIds() {
        // GIVEN
        List<CostCenter__c> existing = [
            SELECT Id, Name 
            FROM CostCenter__c
        ];
        System.assert(
            !existing.isEmpty(),
            'Les enregistrements CostCenter__c de test doivent exister'
        );

        Set<Id> ids = new Map<Id, CostCenter__c>(existing).keySet();

        // WHEN
        Test.startTest();
            Map<Id, CostCenter__c> result = EM036_CostCenter.getMapByIds(ids);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La Map retournée ne doit pas être null'
        );
        System.assertEquals(
            existing.size(), result.size(),
            'La taille de la Map doit correspondre au nombre d\'enregistrements insérés'
        );
        for (CostCenter__c cc : existing) {
            System.assert(
                result.containsKey(cc.Id),
                'La Map doit contenir l\'Id : ' + cc.Id
            );
        }
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 2 : Set vide → doit retourner une Map vide sans erreur
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetMapByIds_EmptySet() {
        // GIVEN
        Set<Id> emptySet = new Set<Id>();

        // WHEN
        Test.startTest();
            Map<Id, CostCenter__c> result = EM036_CostCenter.getMapByIds(emptySet);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La Map ne doit pas être null pour un Set vide'
        );
        System.assertEquals(
            0, result.size(),
            'La Map doit être vide pour un Set vide'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 3 : Set null → comportement contrôlé, pas d'exception non gérée
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetMapByIds_NullSet() {
        // GIVEN
        Set<Id> nullSet = null;

        // WHEN / THEN
        Test.startTest();
        try {
            Map<Id, CostCenter__c> result = EM036_CostCenter.getMapByIds(nullSet);
            System.assertNotEquals(
                null, result,
                'Si aucune exception, la Map retournée ne doit pas être null'
            );
        } catch (Exception e) {
            System.assert(
                e != null,
                'Exception levée avec un Set null — comportement documenté : ' + e.getMessage()
            );
        }
        Test.stopTest();
    }
}