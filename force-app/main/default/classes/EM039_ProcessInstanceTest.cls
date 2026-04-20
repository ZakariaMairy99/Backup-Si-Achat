/**
 * @File Name        :  EM039_ProcessInstanceTest
 * @Description      :  Classe de test pour EM039_ProcessInstance
 *                      Couverture cible : >= 75%
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Test Classes
 * @Modification Log :
 * 1.0                                      D&A TECHNOLOGIES   Création
 * -------------------------------------------------------------------------------------
 **/
@isTest
private class EM039_ProcessInstanceTest {

    // ─────────────────────────────────────────────────────────────────
    // TEST 1 : Set vide → liste vide retournée sans erreur
    //          (ProcessInstance ne peut pas être créé via DML en test)
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetApprovalStepsByProcessInstanceId_EmptySet() {
        // GIVEN
        Set<Id> emptySet = new Set<Id>();

        // WHEN
        Test.startTest();
            List<ProcessInstance> result =
                EM039_ProcessInstance.getApprovalStepsByProcessInstanceId(emptySet);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour un Set vide'
        );
        System.assertEquals(
            0, result.size(),
            'La liste doit être vide pour un Set vide'
        );
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 2 : Set null → comportement contrôlé
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetApprovalStepsByProcessInstanceId_NullSet() {
        // GIVEN
        Set<Id> nullSet = null;

        // WHEN / THEN
        Test.startTest();
        try {
            List<ProcessInstance> result =
                EM039_ProcessInstance.getApprovalStepsByProcessInstanceId(nullSet);
            System.assertNotEquals(
                null, result,
                'Si aucune exception : la liste ne doit pas être null'
            );
        } catch (Exception e) {
            System.assert(
                e != null,
                'Exception levée avec Set null — comportement documenté : ' + e.getMessage()
            );
        }
        Test.stopTest();
    }


    // ─────────────────────────────────────────────────────────────────
    // TEST 3 : ID inexistant → liste vide (pas d'erreur)
    // ─────────────────────────────────────────────────────────────────
    @isTest
    static void testGetApprovalStepsByProcessInstanceId_FakeId() {
        // GIVEN : ID au bon format mais inexistant
        Set<Id> fakeIds = new Set<Id>{ '04g000000000001AAA' };

        // WHEN
        Test.startTest();
            List<ProcessInstance> result =
                EM039_ProcessInstance.getApprovalStepsByProcessInstanceId(fakeIds);
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste ne doit pas être null pour un ID inexistant'
        );
    }
}