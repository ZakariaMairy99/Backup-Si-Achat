@isTest
private class SM030_TechnicalPaymentTriggerHandlerTest {

    @TestSetup
    static void setupData() {
        Account fournisseur = new Account(Name = 'Fournisseur Test');
        insert fournisseur;
    }

    @isTest
    static void testBeforeInsert_Success() {
        User testUser = createTestUser('DIR_A');
        Account fournisseur = [SELECT Id FROM Account WHERE Name = 'Fournisseur Test' LIMIT 1];

        System.runAs(testUser) {
            TechnicalPayment__c tp = new TechnicalPayment__c(
                OrderingDirectorate__c = 'DIR_A',
                Supplier__c = fournisseur.Id
            );

            Test.startTest();
            try {
                insert tp;
                System.assert(true, 'Insert réussi car la direction correspond.');
            } catch (DmlException e) {
                System.assert(false, 'Erreur inattendue : ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testBeforeInsert_Failure() {
        User testUser = createTestUser('DIR_A');
        Account fournisseur = [SELECT Id FROM Account WHERE Name = 'Fournisseur Test' LIMIT 1];

        System.runAs(testUser) {
            TechnicalPayment__c tp = new TechnicalPayment__c(
                OrderingDirectorate__c = 'DIR_B',
                Supplier__c = fournisseur.Id
            );

            Test.startTest();
            try {
                insert tp;
                System.assert(false, 'Une exception DML était attendue.');
            } catch (DmlException e) {
                System.assert(
                    e.getMessage().contains(Label.SM030_DirectionNotAllowedToCreate),
                    'Message incorrect : ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    private static User createTestUser(String direction) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        String uniqueName = 'user' + DateTime.now().getTime() + '@test.com';
        User u = new User(
            Alias                  = 'tuser',
            Email                  = 'testuser@test.com',
            EmailEncodingKey       = 'UTF-8',
            LastName               = 'Testing',
            LanguageLocaleKey      = 'en_US',
            LocaleSidKey           = 'en_US',
            ProfileId              = p.Id,
            TimeZoneSidKey         = 'America/Los_Angeles',
            UserName               = uniqueName,
            OrderingDirectorate__c = direction
        );
        insert u;
        return u;
    }
}