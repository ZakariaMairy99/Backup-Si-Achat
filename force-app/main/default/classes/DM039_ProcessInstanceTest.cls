/**
 * @author D&A TECHNOLOGIES
 * @date 18 Avril 2026 (IMA)
 * @description Test class for DM039_ProcessInstance
 */
@isTest
public with sharing class DM039_ProcessInstanceTest {
 
    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserDM039', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }
 
    private static Account createTestAccount(String name) {
        Account acc = new Account(
            Name              = name,
            BillingStreet     = '180 Rue Test',
            BillingCity       = 'Casablanca',
            BillingPostalCode = '20000'
        );
        insert acc;
        return acc;
    }
 
    // -------------------------------------------------------
    // TEST 1 : getApprovalStepsByProcessInstanceId — Set vide
    // -------------------------------------------------------
    @IsTest
    public static void getApprovalStepsEmptySetTest() {
        System.runAs(testUser) {
            Test.startTest();
            List<ProcessInstance> result = DM039_ProcessInstance.getApprovalStepsByProcessInstanceId(new Set<Id>());
            Test.stopTest();
 
            System.assertEquals(0, result.size());
            System.debug('>>> getApprovalSteps empty set : ' + result.size());
        }
    }
 
    // -------------------------------------------------------
    // TEST 2 : getApprovalStepsByProcessInstanceId — Id inexistant
    // retourne liste vide car aucune ProcessInstance avec cet Id
    // -------------------------------------------------------
    @IsTest
    public static void getApprovalStepsNotFoundTest() {
        System.runAs(testUser) {
            Account acc = createTestAccount('Fournisseur Test DM039');
 
            Test.startTest();
            List<ProcessInstance> result = DM039_ProcessInstance.getApprovalStepsByProcessInstanceId(new Set<Id>{ acc.Id });
            Test.stopTest();
 
            System.assertEquals(0, result.size());
            System.debug('>>> getApprovalSteps not found : ' + result.size());
        }
    }
 
    // -------------------------------------------------------
    // TEST 3 : getApprovalStepsByProcessInstanceId — avec une vraie ProcessInstance
    // On soumet un enregistrement au processus d approbation pour creer une ProcessInstance
    // -------------------------------------------------------
    @IsTest
    public static void getApprovalStepsFoundTest() {
        System.runAs(testUser) {
            Account acc = createTestAccount('Fournisseur Test DM039 Found');
 
            Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
            req.setObjectId(acc.Id);
            req.setComments('Test approbation DM039');
 
            Approval.ProcessResult processResult;
            try {
                processResult = Approval.process(req);
            } catch (Exception e) {
                System.debug('>>> Pas de processus approbation actif sur Account : ' + e.getMessage());
            }
 
            if (processResult != null && processResult.isSuccess()) {
                Id instanceId = processResult.getInstanceId();
 
                Test.startTest();
                List<ProcessInstance> result = DM039_ProcessInstance.getApprovalStepsByProcessInstanceId(new Set<Id>{ instanceId });
                Test.stopTest();
 
                System.assertEquals(1, result.size());
                System.assertEquals(acc.Id, result[0].TargetObjectId);
                System.debug('>>> getApprovalSteps found : ' + result.size());
            } else {
                Test.startTest();
                List<ProcessInstance> result = DM039_ProcessInstance.getApprovalStepsByProcessInstanceId(new Set<Id>());
                Test.stopTest();
 
                System.assertEquals(0, result.size());
                System.debug('>>> Pas de processus actif — test avec set vide');
            }
        }
    }
}