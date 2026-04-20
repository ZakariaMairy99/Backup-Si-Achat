/**
 * @author D&A TECHNOLOGIES
 * @date 13-Avril-2026 (IMA)
 * @description Test class for WR001_GetApprovalMatrix wrapper class
 */
@isTest
public with sharing class WR001_GetApprovalMatrixTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserWR001', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : Constructeur par défaut
    // Vérifie que le statut initial est bien "Initiale"
    // -------------------------------------------------------
    @IsTest
    public static void constructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();
            Test.stopTest();

            System.assertEquals(WR001_GetApprovalMatrix.STATUS_INITIAL, wrapper.processStatus);
            System.debug('>>> processStatus : ' + wrapper.processStatus);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : getStepByApprovalId — trouve le bon step
    // -------------------------------------------------------
    @IsTest
    public static void getStepByApprovalIdFoundTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();

            WR001_GetApprovalMatrix.Step step1 = new WR001_GetApprovalMatrix.Step();
            step1.ApprovalID = UserInfo.getUserId(); // utilise un Id valide
            step1.ApprovalName = 'Step 1';
            step1.orderStep = 1;

            wrapper.steps = new List<WR001_GetApprovalMatrix.Step>{ step1 };

            Test.startTest();
            WR001_GetApprovalMatrix.Step found = wrapper.getStepByApprovalId(UserInfo.getUserId());
            Test.stopTest();

            System.assertNotEquals(null, found);
            System.assertEquals('Step 1', found.ApprovalName);
            System.debug('>>> Step found : ' + found.ApprovalName);
        }
    }

    // -------------------------------------------------------
    // TEST 3 : getStepByApprovalId — retourne null si pas trouvé
    // -------------------------------------------------------
    @IsTest
    public static void getStepByApprovalIdNotFoundTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();

            WR001_GetApprovalMatrix.Step step1 = new WR001_GetApprovalMatrix.Step();
            step1.ApprovalID = UserInfo.getUserId();
            step1.ApprovalName = 'Step 1';

            wrapper.steps = new List<WR001_GetApprovalMatrix.Step>{ step1 };

            Test.startTest();
            // On cherche avec un ID qui n'existe pas dans la liste
            WR001_GetApprovalMatrix.Step notFound = wrapper.getStepByApprovalId(UserInfo.getOrganizationId());
            Test.stopTest();

            System.assertEquals(null, notFound);
            System.debug('>>> Step not found (expected null) : ' + notFound);
        }
    }

    // -------------------------------------------------------
    // TEST 4 : getInProgressStep — trouve le step "En cours"
    // -------------------------------------------------------
    @IsTest
    public static void getInProgressStepFoundTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();

            WR001_GetApprovalMatrix.Step step1 = new WR001_GetApprovalMatrix.Step();
            step1.stepStatus = WR001_GetApprovalMatrix.STATUS_INITIAL;
            step1.orderStep = 1;

            WR001_GetApprovalMatrix.Step step2 = new WR001_GetApprovalMatrix.Step();
            step2.stepStatus = WR001_GetApprovalMatrix.STATUS_INPROGRESS;
            step2.orderStep = 2;

            wrapper.steps = new List<WR001_GetApprovalMatrix.Step>{ step1, step2 };

            Test.startTest();
            WR001_GetApprovalMatrix.Step inProgress = wrapper.getInProgressStep();
            Test.stopTest();

            System.assertNotEquals(null, inProgress);
            System.assertEquals(WR001_GetApprovalMatrix.STATUS_INPROGRESS, inProgress.stepStatus);
            System.debug('>>> InProgress step found : ' + inProgress.stepStatus);
        }
    }

    // -------------------------------------------------------
    // TEST 5 : getInProgressStep — retourne null si aucun step "En cours"
    // -------------------------------------------------------
    @IsTest
    public static void getInProgressStepNotFoundTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();

            WR001_GetApprovalMatrix.Step step1 = new WR001_GetApprovalMatrix.Step();
            step1.stepStatus = WR001_GetApprovalMatrix.STATUS_INITIAL;

            wrapper.steps = new List<WR001_GetApprovalMatrix.Step>{ step1 };

            Test.startTest();
            WR001_GetApprovalMatrix.Step result = wrapper.getInProgressStep();
            Test.stopTest();

            System.assertEquals(null, result);
            System.debug('>>> No InProgress step (expected null) : ' + result);
        }
    }

    // -------------------------------------------------------
    // TEST 6 : removeStep — supprime bien un step de la liste
    // -------------------------------------------------------
    @IsTest
    public static void removeStepTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();

            WR001_GetApprovalMatrix.Step step1 = new WR001_GetApprovalMatrix.Step();
            step1.orderStep = 1;
            step1.ApprovalName = 'Step A';

            WR001_GetApprovalMatrix.Step step2 = new WR001_GetApprovalMatrix.Step();
            step2.orderStep = 2;
            step2.ApprovalName = 'Step B';

            wrapper.steps = new List<WR001_GetApprovalMatrix.Step>{ step1, step2 };

            Test.startTest();
            wrapper.removeStep(step1);
            Test.stopTest();

            System.assertEquals(1, wrapper.steps.size());
            System.assertEquals('Step B', wrapper.steps[0].ApprovalName);
            System.debug('>>> Steps after remove : ' + wrapper.steps.size());
        }
    }

    // -------------------------------------------------------
    // TEST 7 : getNextStepElement — retourne le step suivant
    // -------------------------------------------------------
    @IsTest
    public static void getNextStepElementFoundTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();

            WR001_GetApprovalMatrix.Step step1 = new WR001_GetApprovalMatrix.Step();
            step1.orderStep = 1;
            step1.ApprovalName = 'Step 1';

            WR001_GetApprovalMatrix.Step step2 = new WR001_GetApprovalMatrix.Step();
            step2.orderStep = 2;
            step2.ApprovalName = 'Step 2';

            wrapper.steps = new List<WR001_GetApprovalMatrix.Step>{ step1, step2 };

            Test.startTest();
            WR001_GetApprovalMatrix.Step next = wrapper.getNextStepElement(step1);
            Test.stopTest();

            System.assertNotEquals(null, next);
            System.assertEquals('Step 2', next.ApprovalName);
            System.debug('>>> Next step : ' + next.ApprovalName);
        }
    }

    // -------------------------------------------------------
    // TEST 8 : getNextStepElement — retourne null si dernier step
    // -------------------------------------------------------
    @IsTest
    public static void getNextStepElementNullTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix wrapper = new WR001_GetApprovalMatrix();

            WR001_GetApprovalMatrix.Step step1 = new WR001_GetApprovalMatrix.Step();
            step1.orderStep = 1;
            step1.ApprovalName = 'Step 1';

            wrapper.steps = new List<WR001_GetApprovalMatrix.Step>{ step1 };

            Test.startTest();
            WR001_GetApprovalMatrix.Step next = wrapper.getNextStepElement(step1);
            Test.stopTest();

            System.assertEquals(null, next);
            System.debug('>>> No next step (expected null) : ' + next);
        }
    }

    // -------------------------------------------------------
    // TEST 9 : Step — constructeur par défaut
    // Vérifie que stepStatus = "Initiale" et createdbyid = null
    // -------------------------------------------------------
    @IsTest
    public static void stepConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();
            Test.stopTest();

            System.assertEquals(WR001_GetApprovalMatrix.STATUS_INITIAL, step.stepStatus);
            System.assertEquals(null, step.createdbyid);
            System.debug('>>> Step default status : ' + step.stepStatus);
        }
    }

    // -------------------------------------------------------
    // TEST 10 : Step.setStepStatus — met à jour le statut
    // -------------------------------------------------------
    @IsTest
    public static void setStepStatusTest() {
        System.runAs(testUser) {
            WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();

            Test.startTest();
            step.setStepStatus(WR001_GetApprovalMatrix.STATUS_REJECTED);
            Test.stopTest();

            System.assertEquals(WR001_GetApprovalMatrix.STATUS_REJECTED, step.stepStatus);
            System.debug('>>> Step status after set : ' + step.stepStatus);
        }
    }
}