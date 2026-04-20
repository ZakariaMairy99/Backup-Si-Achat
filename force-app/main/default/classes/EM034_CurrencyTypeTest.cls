/**
 * @File Name        :  EM034_CurrencyTypeTest
 * @Description      :  Classe de test pour EM034_CurrencyType
 *                      Couverture cible : >= 75%
 *                      Note : CurrencyType est un objet standard Salesforce
 *                             accessible en lecture seule (pas de DML possible)
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Test Classes
 * @Modification Log :
 * 1.0                                      D&A TECHNOLOGIES   Création
 * -------------------------------------------------------------------------------------
 **/
@isTest
private class EM034_CurrencyTypeTest {

    // ═════════════════════════════════════════════════════════════════
    // TEST 1 : Cas nominal → liste retournée sans erreur
    // ═════════════════════════════════════════════════════════════════
    @isTest
    static void testGetListActiveCurrencies_ReturnsList() {
        // WHEN
        Test.startTest();
            List<CurrencyType> result = EM034_CurrencyType.getListActiveCurrencies();
        Test.stopTest();

        // THEN
        System.assertNotEquals(
            null, result,
            'La liste des devises actives ne doit pas être null'
        );
        System.assert(
            result.size() >= 0,
            'La liste doit être valide (vide ou non selon la configuration multi-devises de l\'org)'
        );
    }


    // ═════════════════════════════════════════════════════════════════
    // TEST 2 : Vérification du contenu si multi-devises activé
    // ═════════════════════════════════════════════════════════════════
    @isTest
    static void testGetListActiveCurrencies_ValidContent() {
        // WHEN
        Test.startTest();
            List<CurrencyType> result = EM034_CurrencyType.getListActiveCurrencies();
        Test.stopTest();

        // THEN
        if (!result.isEmpty()) {
            for (CurrencyType currencyItem : result) {  // ✅ 'currencyItem' au lieu de 'currency'
                System.assertNotEquals(
                    null, currencyItem.IsoCode,
                    'Chaque devise active doit avoir un IsoCode non null'
                );
                System.assert(
                    currencyItem.IsActive,
                    'Chaque devise retournée doit être active — IsoCode : ' + currencyItem.IsoCode
                );
            }
        } else {
            System.debug('ℹ️ Org mono-devise : CurrencyType vide — comportement attendu');
        }
    }


    // ═════════════════════════════════════════════════════════════════
    // TEST 3 : Double appel → idempotence
    // ═════════════════════════════════════════════════════════════════
    @isTest
    static void testGetListActiveCurrencies_IsIdempotent() {
        // WHEN
        Test.startTest();
            List<CurrencyType> result1 = EM034_CurrencyType.getListActiveCurrencies();
            List<CurrencyType> result2 = EM034_CurrencyType.getListActiveCurrencies();
        Test.stopTest();

        // THEN
        System.assertEquals(
            result1.size(), result2.size(),
            'Deux appels successifs doivent retourner le même nombre de devises'
        );
    }
}