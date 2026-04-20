@isTest
private class SM024_CreateMilestonesInvoicesTest {

    @testSetup
    static void setupData() {
        // Créer un fournisseur
        Account supp = new Account(Name = 'Fournisseur Test');
        insert supp;

        // 1. Contrat Valide (pour le Happy Path)
        Contract__c cOk = new Contract__c(
            NomFournisseur__c = supp.Id,
            Status__c = EM008_Contract.APPROAVAL_STATUS_APPROVED,
            PaymentMethod__c = 'Virement',
            PaymentConditions__c = '30 jours',
            CurrencyIsoCode = 'MAD'
        );
        
        // 2. Contrat Invalide (pour tester le clNotProcessed et le log d'erreur)
        Contract__c cErr = new Contract__c(
            NomFournisseur__c = supp.Id,
            Status__c = EM008_Contract.APPROAVAL_STATUS_APPROVED,
            PaymentMethod__c = null, // Provoquera l'erreur
            PaymentConditions__c = null
        );
        insert new List<Contract__c>{cOk, cErr};

        // Création des Milestones
        List<ContractLine__c> lines = new List<ContractLine__c>();
        Date targetDate = Date.today().addDays(2);

        // Ligne Standard pour le contrat OK
        lines.add(new ContractLine__c(
            Contract__c = cOk.Id,
            MilestoneDate__c = targetDate,
            TECH_IsGeneratedForRAS__c = false,
            TTCAmountInvoiced__c = 1000,
            HTAmount__c = 800,
            TVAAmount__c = 200,
            Status__c = 'Planifié'
        ));

        // Ligne RAS pour le contrat OK (même date) -> Déclenchera le bloc RAS
        lines.add(new ContractLine__c(
            Contract__c = cOk.Id,
            MilestoneDate__c = targetDate,
            TECH_IsGeneratedForRAS__c = true,
            TTCAmountInvoiced__c = 100,
            HTAmount__c = 100,
            Status__c = 'Planifié'
        ));

        // Ligne pour le contrat Erreur
        lines.add(new ContractLine__c(
            Contract__c = cErr.Id,
            MilestoneDate__c = targetDate,
            TECH_IsGeneratedForRAS__c = false
        ));

        insert lines;
    }

    @isTest
    static void testCompleteFlow() {
        // Récupérer toutes les données avec les champs requis par la méthode
        List<ContractLine__c> milestones = [SELECT Id, Contract__c, Entity__c, MilestoneDate__c, 
                                            TECH_IsGeneratedForRAS__c, TTCAmountInvoiced__c, 
                                            HTAmount__c, TVAAmount__c, CompleteDescription__c,
                                            CostCenter__c, PurchaseFamilyCode__c, TVACode__c,
                                            Contract__r.NomFournisseur__c, Status__c
                                            FROM ContractLine__c];

        Test.startTest();
        SM024_CreateMilestonesInvoices.CreateInvoices(milestones);
        Test.stopTest();

        // ASSERTIONS
        // 1. Vérifier qu'une facture a été créée pour le contrat valide
        List<Invoice__c> invs = [SELECT Id, Status__c FROM Invoice__c];
        Assert.isTrue(invs.size() > 0, 'Une facture aurait dû être créée');

        // 2. Vérifier que la ligne d'erreur a été marquée
        ContractLine__c errorLine = [SELECT Id, TECH_MilestoneHasError__c FROM ContractLine__c 
                                    WHERE Contract__r.PaymentMethod__c = null LIMIT 1];
        Assert.isTrue(errorLine.TECH_MilestoneHasError__c, 'La ligne devrait avoir TECH_MilestoneHasError__c à true');
    }
}