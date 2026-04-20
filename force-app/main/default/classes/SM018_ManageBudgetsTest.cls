@isTest
private class SM018_ManageBudgetsTest {

    @isTest
    static void testUpdateLinesWithBudget() {
        // 1. SETUP - Création des données de test
        // Création d'un Cost Center pour l'ID requis
        Account cc = new Account(Name = 'Test Cost Center');
        insert cc;

        // Utilisation de SObject générique comme dans votre capture
        // Remplacez 'Account' par le nom de votre objet réel si nécessaire
        SObject line = Schema.getGlobalDescribe().get('Account').newSObject();

        // On remplit les champs via .put() pour bypasser la vérification de type à la compilation
        line.put('HTAmount__c', 100.0);
        line.put('TECH_TVAAmount__c', 20.0);
        line.put('CurrencyIsoCode', 'EUR');
        line.put('TECH_BudgetYear__c', '2026');
        line.put('CostCenter__c', cc.Id);

        List<SObject> lines = new List<SObject>{ line };

        // 3. EXECUTION
        Test.startTest();
        // On passe 'null' pour le Savepoint car votre méthode le gère
        SM018_ManageBudgets.updateLinesWithBudget(lines, null);
        Test.stopTest();

        // 4. VERIFICATION
        // Correction de la ligne 53 : ajout de la quote fermante et du point-virgule
        System.assertNotEquals(null, line.get('Budget__c'), 'Le budget devrait être trouvé');
    }
}