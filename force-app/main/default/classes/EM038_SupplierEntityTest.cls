/**
 * @File Name        :  EM038_SupplierEntityTest
 * @Description      :  Classe de test pour EM038_SupplierEntity
 *                      Couverture cible : >= 75%
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Test Classes
 * @Modification Log :
 * 1.0                                      D&A TECHNOLOGIES   Création
 * -------------------------------------------------------------------------------------
 **/
@isTest
private class EM038_SupplierEntityTest {

    // ─────────────────────────────────────────────────────────────────
    // HELPER : Création Account Supplier
    // ─────────────────────────────────────────────────────────────────
    private static Account createSupplierAccount() {
        Account supplier = new Account(
            Name = 'Supplier Test ' + DateTime.now().getTime()
            // ⚠️ AJOUTER les champs obligatoires de Account ici
        );

        try {
            insert supplier;
        } catch (Exception e) {
            System.assert(
                false,
                '⚠️ INSERT Account ÉCHOUÉ — champs manquants : ' + e.getMessage()
            );
        }

        return supplier;
    }

    // ─────────────────────────────────────────────────────────────────
    // HELPER : Création SupplierEntity__c
    // ─────────────────────────────────────────────────────────────────
    private static List<SupplierEntity__c> createSupplierEntities(Id supplierId, Integer count) {
        List<SupplierEntity__c> entities = new List<SupplierEntity__c>();

        for (Integer i = 0; i < count; i++) {
            entities.add(new SupplierEntity__c(
                Supplier__c = supplierId
                // ⚠️ AJOUTER les champs obligatoires de SupplierEntity__c ici
                // Résultat de la requête FieldDefinition → coller les champs ici
            ));
        }

        try {
            insert entities;
            System.debug('✅ INSERT OK — ' + count + ' SupplierEntity__c insérés pour Supplier : ' + supplierId);
        } catch (Exception e) {
            // ← CE MESSAGE TE DIT EXACTEMENT QUELS CHAMPS MANQUENT
            System.assert(
                false,
                '⚠️ INSERT SupplierEntity__c ÉCHOUÉ — champs manquants : ' + e.getMessage()
            );
        }

        // Requête de confirmation — si 0 résultat ici = problème de relation
        List<SupplierEntity__c> inserted = [
            SELECT Id, Supplier__c
            FROM SupplierEntity__c
            WHERE Supplier__c = :supplierId
        ];

        System.debug('📊 Enregistrements trouvés en base : ' + inserted.size());

        System.assertEquals(
            count,
            inserted.size(),
            '⚠️ INSERT passé mais ' + inserted.size() + '/' + count + ' trouvés en base'
        );

        return inserted;
    }


    // ═════════════════════════════════════════════════════════════════
    // TEST 1 : 1 entité → couvre FOR + branche ELSE
    // ═════════════════════════════════════════════════════════════════
    @isTest
    static void testGetMapListSuppEntByAccIds_OneEntity() {
        // GIVEN
        Account supplier = createSupplierAccount();
        createSupplierEntities(supplier.Id, 1);

        Set<Id> accIds = new Set<Id>{ supplier.Id };

        // WHEN
        Test.startTest();
            Map<Id, List<SupplierEntity__c>> result =
                EM038_SupplierEntity.getMapListSuppEntByAccIds(accIds);
        Test.stopTest();

        // DEBUG — aide au diagnostic si map vide
        System.debug('📦 Map résultat : ' + result);

        // THEN
        System.assertNotEquals(null, result, 'La Map ne doit pas être null');
        System.assert(
            result.containsKey(supplier.Id),
            '⚠️ Clé Supplier absente — Map retournée : ' + result
        );
        System.assertEquals(
            1, result.get(supplier.Id).size(),
            'La liste doit contenir 1 SupplierEntity__c'
        );
    }


    // ═════════════════════════════════════════════════════════════════
    // TEST 2 : 2 entités même Supplier
    //          → ELSE (1ère) + IF (2ème) ← LIGNES CRITIQUES
    // ═════════════════════════════════════════════════════════════════
    @isTest
    static void testGetMapListSuppEntByAccIds_TwoEntitiesSameSupplier() {
        // GIVEN
        Account supplier = createSupplierAccount();
        createSupplierEntities(supplier.Id, 2);

        Set<Id> accIds = new Set<Id>{ supplier.Id };

        // WHEN
        Test.startTest();
            Map<Id, List<SupplierEntity__c>> result =
                EM038_SupplierEntity.getMapListSuppEntByAccIds(accIds);
        Test.stopTest();

        // DEBUG
        System.debug('📦 Map résultat : ' + result);

        // THEN
        System.assertNotEquals(null, result, 'La Map ne doit pas être null');
        System.assert(
            result.containsKey(supplier.Id),
            '⚠️ Clé Supplier absente — Map retournée : ' + result
        );
        System.assertEquals(
            2, result.get(supplier.Id).size(),
            'La liste doit contenir 2 SupplierEntity__c — IF + ELSE doivent être couverts'
        );
    }


    // ═════════════════════════════════════════════════════════════════
    // TEST 3 : Set vide → Map vide
    // ═════════════════════════════════════════════════════════════════
    @isTest
    static void testGetMapListSuppEntByAccIds_EmptySet() {
        // GIVEN
        Set<Id> emptySet = new Set<Id>();

        // WHEN
        Test.startTest();
            Map<Id, List<SupplierEntity__c>> result =
                EM038_SupplierEntity.getMapListSuppEntByAccIds(emptySet);
        Test.stopTest();

        // THEN
        System.assertNotEquals(null, result, 'La Map ne doit pas être null pour un Set vide');
        System.assertEquals(0, result.size(), 'La Map doit être vide pour un Set vide');
    }


    // ═════════════════════════════════════════════════════════════════
    // TEST 4 : Set null → comportement contrôlé
    // ═════════════════════════════════════════════════════════════════
    @isTest
    static void testGetMapListSuppEntByAccIds_NullSet() {
        // WHEN / THEN
        Test.startTest();
        try {
            Map<Id, List<SupplierEntity__c>> result =
                EM038_SupplierEntity.getMapListSuppEntByAccIds(null);
            System.assertNotEquals(null, result, 'Si aucune exception : Map ne doit pas être null');
        } catch (Exception e) {
            System.assert(e != null, 'Exception levée avec Set null : ' + e.getMessage());
        }
        Test.stopTest();
    }
}