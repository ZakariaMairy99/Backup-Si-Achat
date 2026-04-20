/**
 * @File Name        :  EM044_InterfaceU3RASmdt​Test
 * @Description      :  Classe de test pour EM044_InterfaceU3RASmdt
 *                      Couverture cible : >= 75%
 *                      Note : Custom Metadata accessible en test sans DML
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Test Classes
 * @Modification Log :
 * 1.0                                      D&A TECHNOLOGIES   Création
 * -------------------------------------------------------------------------------------
 **/
@isTest
private class EM044_InterfaceU3RASmdtTest {

    // ─────────────────────────────────────────────────────────────────
    // TEST 1 : Noms d'interface existants dans les Custom Metadata
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetMapByInterfaceName_ExistingNames() {
        // GIVEN : Récupérer les DeveloperName existants
        List<Interface_U3_RAS__mdt> allParams = [
            SELECT DeveloperName
            FROM Interface_U3_RAS__mdt
            LIMIT 5
        ];

        Set<String> interfaceNames = new Set<String>();
        for (Interface_U3_RAS__mdt param : allParams) {
            interfaceNames.add(param.DeveloperName);
        }

        // WHEN
        Test.startTest();
            Map<String, Interface_U3_RAS__mdt> result =
                EM044_InterfaceU3RASmdt.getMapByInterfaceName(interfaceNames);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La Map ne doit pas être null'
        );
        if (!allParams.isEmpty()) {
            System.assert(
                result.size() > 0,
                'La Map doit contenir des entrées si des metadata existent'
            );
            for (Interface_U3_RAS__mdt param : allParams) {
                System.assert(
                    result.containsKey(param.DeveloperName),
                    'La Map doit contenir le DeveloperName : ' + param.DeveloperName
                );
            }
        }
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 2 : Nom d'interface inexistant → Map vide
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetMapByInterfaceName_UnknownName() {
        // GIVEN
        Set<String> unknownNames = new Set<String>{ 'INTERFACE_U3_INEXISTANTE_XYZ_999' };

        // WHEN
        Test.startTest();
            Map<String, Interface_U3_RAS__mdt> result =
                EM044_InterfaceU3RASmdt.getMapByInterfaceName(unknownNames);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La Map ne doit pas être null pour un nom inconnu'
        );
        System.assertEquals(
            0, result.size(),
            'La Map doit être vide pour un nom d\'interface inexistant'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 3 : Set vide → Map vide
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetMapByInterfaceName_EmptySet() {
        // GIVEN
        Set<String> emptySet = new Set<String>();

        // WHEN
        Test.startTest();
            Map<String, Interface_U3_RAS__mdt> result =
                EM044_InterfaceU3RASmdt.getMapByInterfaceName(emptySet);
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
}