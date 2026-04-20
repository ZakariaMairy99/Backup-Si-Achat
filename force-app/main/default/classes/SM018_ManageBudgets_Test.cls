@isTest
public class SM018_ManageBudgets_Test {

    @isTest
    static void testUpdateLinesWithBudget() {

        // 1. Création des données de test
        Entity__c entity = new Entity__c(Name = 'Test Entity');
        insert entity;

        CostCenter__c costCenter = new CostCenter__c(
            Name = 'CC1',
            Department__c = 'IT'
        );
        insert costCenter;

        PurchaseFamilyCode__c pfc = new PurchaseFamilyCode__c(
            Name = 'PFC1'
        );
        insert pfc;

        // Note : On ne définit pas 'Name' (Auto-number) ni 'RemainingCommittedAmount__c' (Formula/Rollup)
        Budget__c budget = new Budget__c(
            Year__c = '2026',
            Entity__c = entity.Id,
            CostCenter__c = costCenter.Id,
            PurchaseFamilyCode__c = pfc.Id,
            CommittedAmount__c = 0
        );
        insert budget;

        // 2. Création d'une ligne via SObject pour coller à la méthode générique
        // On récupère le type dynamiquement comme dans votre code initial
        SObject line = Schema.getGlobalDescribe().get('PurchaseOrderLine__c').newSObject();
        line.put('Entity__c', entity.Id);
        line.put('CostCenter__c', costCenter.Id);
        line.put('PurchaseFamilyCode__c', pfc.Id);
        line.put('TECH_BudgetYear__c', '2026');
        line.put('HTAmount__c', 100);
        line.put('TECH_TVAAmount__c', 20);
        line.put('CurrencyIsoCode', 'EUR');
        
        // On insère la ligne pour qu'elle ait un ID réel (important pour les Maps d'ID)
        insert line;

        List<SObject> lines = new List<SObject>{ line };

        Test.startTest();

        // 3. Appel de la méthode à tester
        SM018_ManageBudgets.updateLinesWithBudget(lines, null);

        Test.stopTest();

        // 4. Vérifications
        System.assertEquals(true, (Boolean)line.get('TECH_BudgetFilled__c'), 'Le flag TECH_BudgetFilled__c devrait être à true');
        System.assertNotEquals(null, line.get('Budget__c'), 'Le champ Budget__c devrait être rempli par la méthode');
    }


    @isTest
    static void testRemoveOldEngagedBudgets() {

        // 1. Création données
        Budget__c budget = new Budget__c(
            Year__c = '2026',
            CommittedAmount__c = 500
        );
        insert budget;

        // Création d'une ligne liée au budget
        SObject line = Schema.getGlobalDescribe().get('PurchaseOrderLine__c').newSObject();
        line.put('Budget__c', budget.Id);
        line.put('HTAmount__c', 100);
        line.put('TECH_TVAAmount__c', 20);
        line.put('CurrencyIsoCode', 'EUR');
        insert line;

        // On utilise l'ID réel généré par l'insert
        Map<Id, SObject> mapLines = new Map<Id, SObject>();
        mapLines.put(line.Id, line);

        Test.startTest();

        // 2. Appel méthode
        SM018_ManageBudgets.removeOldEngagedBudgets(mapLines);

        Test.stopTest();

        // 3. Vérification : On vérifie que le CommittedAmount a bien été impacté
        Budget__c updatedBudget = [SELECT CommittedAmount__c FROM Budget__c WHERE Id = :budget.Id];
        // Note: L'assertion exacte dépend de la logique de calcul dans votre classe SM018
        System.assert(updatedBudget.CommittedAmount__c < 500, 'Le montant engagé du budget devrait avoir diminué');
    }
}