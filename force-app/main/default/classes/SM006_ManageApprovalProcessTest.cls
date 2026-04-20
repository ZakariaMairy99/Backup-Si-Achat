/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class SM006_ManageApprovalProcessTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }
    
    @IsTest
    public static void  mainMethodeTest() {
        System.runAs(testUser){
            TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),User__c = testUser.Id ), 'TestFactoryDefaults.AbsenceDefaults',true);            
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 

            Test.startTest();	
                SM006_ManageApprovalProcess.mainMethode(absenceList);
                List<SFDCError__c> errors = EM035_SFDCError.getAll();
                System.assertEquals(errors.size(), 0);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  mainMethodeErrorTest() {
        System.runAs(testUser){
            Absence__c abs = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),User__c = testUser.Id ), 'TestFactoryDefaults.AbsenceDefaults',true);            
            //l'erreur que je vais declencher c'est le manque des fields Dans le select, du coup la method 'mainMethode' va generer une erreur
            List<Absence__c> absenceList = (List<Absence__c>)ObjectUtils.getRecordById('Absence__c','Id',new Set<Id>{abs.Id}); 
            Test.startTest();	
                SM006_ManageApprovalProcess.mainMethode(absenceList);
                List<SFDCError__c> errors = EM035_SFDCError.getAll();
                System.assert(errors.size()>0);
            Test.stopTest();
        } 
    }


    @IsTest
    public static void  manageApprovalProcessTest() {
        System.runAs(testUser){
            Absence__c newAbs = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),User__c = testUser.Id ), 'TestFactoryDefaults.AbsenceDefaults',true);
            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today()-4,EndDate__c=System.TODAY()-1,User__c = testUser.Id), 'TestFactoryDefaults.AbsenceDefaults',true);
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                SM006_ManageApprovalProcess.manageApprovalProcess(absenceList);
            Test.stopTest();
            List<Absence__c> absenceInProgressList = new List<Absence__c>();
            List<Absence__c> absenceClosedList = new List<Absence__c>();
            for(Absence__c absence : absenceList ){
                if( absence.StartDate__c == System.TODAY() ){
                    absenceInProgressList.add(absence);
                }
                if( (absence.EndDate__c + 1) == System.TODAY()){
                    absenceClosedList.add(absence);
                }
            }
            System.assert(absenceInProgressList.size() > 0);
            System.assert(absenceClosedList.size() > 0);
        } 
    }

    @IsTest
    public static void  delegationProcessUser_IsRemoved_Equal_False_Test() {
        /* ***** Absence Cas 1  **** */
         /* 
             IsUser__c =true
             UserIdOrGroupId__c = 123
             DelegatedUser__c = 123
             DelegatedGroup__c = null
             User__c = 456
         */
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
            Absence__c newAbs = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),IsUser__c=true,User__c = testUser.Id,
                                UserIdOrGroupId__c =siAchatUser.Id,DelegatedUser__c =siAchatUser.Id ),'TestFactoryDefaults.AbsenceDefaults',true);        
            
            ApprovalMatrixParameter__c amp = (ApprovalMatrixParameter__c)TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=testUser.Id),
                                                                            'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                Boolean isRemoved = false;
                SM006_ManageApprovalProcess.delegationProcess(absenceList,isRemoved);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  delegationProcessGroup_IsRemoved_Equal_False_Test() {
        /* ***** Absence  Cas 2  **** */
        /* 
            IsUser__c =false
            UserIdOrGroupId__c = 123
            DelegatedUser__c = null
            DelegatedGroup__c = 123
            User__c = 456
        */
        System.runAs(testUser){
            Group grp = new Group(name = 'Test Group1',Type = 'Regular'); 
            insert grp; 
            
            Absence__c newAbs = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),IsUser__c=false,User__c = testUser.Id,
                                UserIdOrGroupId__c =grp.Id,DelegatedGroup__c =grp.Name ),'TestFactoryDefaults.AbsenceDefaults',true);        
            
            ApprovalMatrixParameter__c amp = (ApprovalMatrixParameter__c)TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=testUser.Id),
                                                                            'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                Boolean isRemoved = false;
                SM006_ManageApprovalProcess.delegationProcess(absenceList,isRemoved);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  delegationProcessDelete_IsRemoved_Equal_True_Test() {
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today()-4,EndDate__c=System.TODAY()-1,User__c = testUser.Id,
                                IsUser__c=true,UserIdOrGroupId__c = siAchatUser.Id,DelegatedUser__c =siAchatUser.Id), 'TestFactoryDefaults.AbsenceDefaults',true);
            ApprovalMatrixParameter__c amp = (ApprovalMatrixParameter__c)TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=testUser.Id),
                                                                            'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                Boolean isRemoved = true;
                SM006_ManageApprovalProcess.delegationProcess(absenceList,isRemoved);
            Test.stopTest();
        } 
    }

    //the user who is absent (and assigne a user as delegate) is already a delegate of another user 
    @IsTest
    public static void  delegationProcessAbsentUserIsAlready_A_DelegateOfAnotherUser_Test() {
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
            Absence__c newAbs = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),IsUser__c=true,User__c = testUser.Id,
                                UserIdOrGroupId__c =siAchatUser.Id,DelegatedUser__c =siAchatUser.Id ),'TestFactoryDefaults.AbsenceDefaults',true);        
            
            ApprovalMatrixParameter__c amp = (ApprovalMatrixParameter__c)TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=siAchatUser.Id,DelegatedUser__c=testUser.Id),
                                                                            'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                Boolean isRemoved = false;
                SM006_ManageApprovalProcess.delegationProcess(absenceList,isRemoved);
            Test.stopTest();
        } 
    }

    //the user who is absent (and assigne a grp as delegate) is already a delegate of another User 
    @IsTest
    public static void  delegationProcessAbsentUserIsAlready_A_DelegateOfAnotherCaseGrp_Test() {
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
            Group grp = new Group(name = 'Test Group1',Type = 'Regular'); 
            insert grp;
            Absence__c newAbs = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),IsUser__c=false,User__c = testUser.Id,
                                UserIdOrGroupId__c =grp.Id,DelegatedGroup__c =grp.Name ),'TestFactoryDefaults.AbsenceDefaults',true);        
            
            ApprovalMatrixParameter__c amp = (ApprovalMatrixParameter__c)TestFactory.createSObject(new ApprovalMatrixParameter__c(Country__c = 'MA',Approval__c=siAchatUser.Id,DelegatedUser__c=testUser.Id),
                                                                            'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                Boolean isRemoved = false;
                SM006_ManageApprovalProcess.delegationProcess(absenceList,isRemoved);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  manageTaskTest() {
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
            Absence__c newAbs = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),IsUser__c=true,User__c = testUser.Id,
                                UserIdOrGroupId__c =siAchatUser.Id,DelegatedUser__c =siAchatUser.Id ),'TestFactoryDefaults.AbsenceDefaults',true);        
            String sobjectName = 'Absence__c';
            Task tsk = new Task();
            tsk.Subject = String.format(Label.ApprovalProcessActionsController_ApprobationTaskSubject, new List<String>{sobjectName});
            tsk.Description = String.format(Label.ApprovalProcessActionsController_ApprobationtaskDescription, new List<String>{sobjectName});
            tsk.Status = 'Open';
            tsk.Priority = 'Normal';
            tsk.WhatId = newAbs.Id;
            tsk.OwnerId = testUser.Id;
            insert tsk;            

            Boolean isRemoved=false;
            Map<Id,Map<Id,Id>> mapOwnerIdMapByWhatId = new Map<Id,Map<Id,Id>>();//  MapInfo: (WhatId) ===> ( <(oldOwnerId) ==> (newOwnerId)> )
            Map<Id,Id> mapOwner = new Map<Id,Id>();
            mapOwner.put(testUser.Id,siAchatUser.Id);
            mapOwnerIdMapByWhatId.put(tsk.WhatId,mapOwner);
            Test.startTest();	
                SM006_ManageApprovalProcess.manageTask(mapOwnerIdMapByWhatId , isRemoved);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  newApprovalHistoryAccountCaseTest() {
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            Test.startTest();
                ApprovationHistory__c appTest = SM006_ManageApprovalProcess.newApprovalHistory('action','Comment','Account',acc.Id);
                System.assertEquals(appTest.Provider__c, acc.Id);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void  newApprovalHistoryOtherObjCaseTest() {
        System.runAs(testUser){
        	Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
             Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(Pays__c='MA'), 'TestFactoryDefaults.EntityeDefaults',true);
             VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
             Contract__c milestoneContrat = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id ,NbrNotifPerDayBeforeContractExp__c=0, 
                                                                                         RecordTypeId =EM008_Contract.MILESTONE_RECORDTYPE_ID,ExpirationDate__c=System.Today()),
                                                                                         'TestFactoryDefaults.ContratDefaults',true);
             PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                                  'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Test.startTest();	
                ApprovationHistory__c appTest = SM006_ManageApprovalProcess.newApprovalHistory('action','Comment','PurchaseOrder__c',da.Id);
                System.assertEquals(appTest.PurchaseOrder__c, da.Id);
            Test.stopTest();
        } 
    }


    @IsTest
    public static void  delegationProcessInApprovalStepsJson_IsRemoved_Equal_false_Test() {//absenceInProgressList
        System.runAs(testUser){
            Id profId = TestFactoryDefaults.getProfileAdminId();
            User user1 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);
            User user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test2', FirstName ='TEST2'  ), 'TestFactoryDefaults.UserDefaults',true);
            ApprovalMatrixParameter__c conAppMatx  =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , 
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier',Approval__c=user1.Id ,Role__c ='Achat'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            ApprovalMatrixParameter__c conAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA',
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier', Approval__c=user2.Id, Role__c ='DAF'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            

            Account acc = (Account)TestFactory.createSObject(new Account(RecordTypeId = EM001_Account.RT_LocalSupplier), 'TestFactoryDefaults.AccountDefaults',true);
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submit for approbation');
            //WR001_GetApprovalMatrix approvalSteps = ApprovalProcessActionsController.getApprovalStepsJson(acc.Id);

            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),User__c = user1.Id,
                                IsUser__c=true,UserIdOrGroupId__c = testUser.Id,DelegatedUser__c =testUser.Id), 'TestFactoryDefaults.AbsenceDefaults',true);
            
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                SM006_ManageApprovalProcess.delegationProcessInApprovalStepsJson(absenceList,false);
            Test.stopTest();
        }
    }

    @IsTest
    public static void  delegationProcessInApprovalStepsJson_IsRemoved_Equal_true_Test() {//absenceClosedList
        System.runAs(testUser){
            Id profId = TestFactoryDefaults.getProfileAdminId();
            User user1 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);
            User user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test2', FirstName ='TEST2'  ), 'TestFactoryDefaults.UserDefaults',true);
            ApprovalMatrixParameter__c conAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , 
                                                                                    RecordTypeDevelopperName__c = 'LocalSupplier',Approval__c=user1.Id ,Role__c ='Achat'),
                                                                                    'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            
            ApprovalMatrixParameter__c conAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA',
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier', Approval__c=user2.Id, Role__c ='DAF'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            

            Account acc = (Account)TestFactory.createSObject(new Account(RecordTypeId = EM001_Account.RT_LocalSupplier ), 'TestFactoryDefaults.AccountDefaults',true);
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submit for approbation');

            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today()-4,EndDate__c=System.TODAY()-1,User__c = user1.Id,
                                IsUser__c=true,UserIdOrGroupId__c = testUser.Id,DelegatedUser__c =testUser.Id), 'TestFactoryDefaults.AbsenceDefaults',true);
            
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                SM006_ManageApprovalProcess.delegationProcessInApprovalStepsJson(absenceList,true);
            Test.stopTest();
        } 
    }

    //the user who is absent (and assigne a user as delegate) is already a delegate of another user ==> isRemoved == false && stp.delegatedApprovalId == userId
    @IsTest
    public static void  delegationProcessInApprovalStepsJson_UserIsAlready_A_DelegateOfAnotherGrp_IsRemoved_Equal_false_Test() {
        System.runAs(testUser){
            Id profId = TestFactoryDefaults.getProfileAdminId();
            User user1 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);
            User user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test2', FirstName ='TEST2'  ), 'TestFactoryDefaults.UserDefaults',true);
            ApprovalMatrixParameter__c conAppMatx  =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , 
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier',Approval__c=user1.Id ,Role__c ='Achat'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            ApprovalMatrixParameter__c conAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA',
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier', Approval__c=user2.Id, Role__c ='DAF'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            

            Account acc = (Account)TestFactory.createSObject(new Account(RecordTypeId = EM001_Account.RT_LocalSupplier), 'TestFactoryDefaults.AccountDefaults',true);
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submit for approbation');
            
            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),User__c = user1.Id,
                                IsUser__c=true,UserIdOrGroupId__c = testUser.Id,DelegatedUser__c =testUser.Id), 'TestFactoryDefaults.AbsenceDefaults',true);
            
            WR001_GetApprovalMatrix approvalSteps = ApprovalProcessActionsController.getApprovalStepsJson(acc.Id);
            approvalSteps.steps[0].delegatedApprovalId = user1.Id ;
            ApprovalProcessActionsController.updateTechApprovalStepField(acc.Id, approvalSteps, null, null);
            
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                SM006_ManageApprovalProcess.delegationProcessInApprovalStepsJson(absenceList,false);
            Test.stopTest();
        }
    }

    //case of isRemoved == true and stp.delegatedApprovalId != null && stp.delegatedApprovalId != ''
    @IsTest
    public static void  delegationProcessInApprovalStepsJson_ParticularCase_IsRemoved_Equal_true_Test() {//absenceClosedList
        System.runAs(testUser){
            Id profId = TestFactoryDefaults.getProfileAdminId();
            User user1 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);
            User user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test2', FirstName ='TEST2'  ), 'TestFactoryDefaults.UserDefaults',true);
            ApprovalMatrixParameter__c conAppMatx =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , 
                                                                                    RecordTypeDevelopperName__c = 'LocalSupplier',Approval__c=user1.Id ,Role__c ='Achat'),
                                                                                    'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            
            ApprovalMatrixParameter__c conAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA',
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier', Approval__c=user2.Id, Role__c ='DAF'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            

            Account acc = (Account)TestFactory.createSObject(new Account(RecordTypeId = EM001_Account.RT_LocalSupplier ), 'TestFactoryDefaults.AccountDefaults',true);
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submit for approbation');
            
            WR001_GetApprovalMatrix approvalSteps = ApprovalProcessActionsController.getApprovalStepsJson(acc.Id);
            approvalSteps.steps[0].delegatedApprovalId = user2.Id ;
            ApprovalProcessActionsController.updateTechApprovalStepField(acc.Id, approvalSteps, null, null);
            
            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today()-4,EndDate__c=System.TODAY()-1,User__c = user1.Id,
                                IsUser__c=true,UserIdOrGroupId__c = testUser.Id,DelegatedUser__c =testUser.Id), 'TestFactoryDefaults.AbsenceDefaults',true);
            
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                SM006_ManageApprovalProcess.delegationProcessInApprovalStepsJson(absenceList,true);
            Test.stopTest();
        } 
    }

    //toDo : in 'manageTask'  First exception on row 0 with id 00T3G000003E3lLUAS; first error: INVALID_CROSS_REFERENCE_KEY
    //the user who is absent (and assigne a grp as delegate) is already a delegate of another user ==> isRemoved == false && stp.delegatedApprovalId == userId
    @IsTest
    public static void  delegationProcessInApprovalStepsJson_IsAlready_A_DelegateOfAnotherCaseGrp_IsRemoved_Equal_false_Test() {
        System.runAs(testUser){
            Id profId = TestFactoryDefaults.getProfileAdminId();
            User user1 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);
            User user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test2', FirstName ='TEST2'  ), 'TestFactoryDefaults.UserDefaults',true);
            ApprovalMatrixParameter__c conAppMatx  =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , 
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier',Approval__c=user1.Id ,Role__c ='Achat'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            ApprovalMatrixParameter__c conAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA',
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier', Approval__c=user2.Id, Role__c ='DAF'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            

            Account acc = (Account)TestFactory.createSObject(new Account(RecordTypeId = EM001_Account.RT_LocalSupplier), 'TestFactoryDefaults.AccountDefaults',true);
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submit for approbation');

            Group grp = new Group(name = 'Test Group1',Type = 'Regular'); 
            insert grp;
            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),User__c = user1.Id,
                                IsUser__c = false,UserIdOrGroupId__c = grp.Id,DelegatedGroup__c =grp.Name), 'TestFactoryDefaults.AbsenceDefaults',true);
            
            WR001_GetApprovalMatrix approvalSteps = ApprovalProcessActionsController.getApprovalStepsJson(acc.Id);
            approvalSteps.steps[0].delegatedApprovalId = user1.Id ;
            ApprovalProcessActionsController.updateTechApprovalStepField(acc.Id, approvalSteps, null, null);
            
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                SM006_ManageApprovalProcess.delegationProcessInApprovalStepsJson(absenceList,false);
            Test.stopTest();
        }
    }

    //toDo : error in 'manageTask'  First exception on row 0 with id 00T3G000003E3lLUAS; first error: INVALID_CROSS_REFERENCE_KEY, invalid cross reference id: []
    @IsTest
    public static void  delegationProcessInApprovalStepsJsonGrpCase_IsRemoves_Equal_false_Test() {//absenceInProgressList
        System.runAs(testUser){
            Id profId = TestFactoryDefaults.getProfileAdminId();
            User user1 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true , LastName = 'test1', FirstName ='TEST1'), 'TestFactoryDefaults.UserDefaults',true);
            User user2 = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true ,  LastName = 'test2', FirstName ='TEST2'  ), 'TestFactoryDefaults.UserDefaults',true);
            ApprovalMatrixParameter__c conAppMatx  =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA' , 
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier',Approval__c=user1.Id ,Role__c ='Achat'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);
            ApprovalMatrixParameter__c conAppMatx2 =  (ApprovalMatrixParameter__c) TestFactory.createSObject(new ApprovalMatrixParameter__c(Object__c ='Account',Country__c = 'MA',
                                                                                        RecordTypeDevelopperName__c = 'LocalSupplier', Approval__c=user2.Id, Role__c ='DAF'),
                                                                                        'TestFactoryDefaults.ApprovalMatrixParameterDefaults',true);  
            

            Account acc = (Account)TestFactory.createSObject(new Account(RecordTypeId = EM001_Account.RT_LocalSupplier), 'TestFactoryDefaults.AccountDefaults',true);
            ApprovalProcessActionsController.submitProcessAction(acc.Id, 'submit for approbation');
            //WR001_GetApprovalMatrix approvalSteps = ApprovalProcessActionsController.getApprovalStepsJson(acc.Id);

            Group grp = new Group(name = 'Test Group1',Type = 'Regular'); 
            insert grp;
            Absence__c newAbs1 = (Absence__c)TestFactory.createSObject(new Absence__c(StartDate__c=System.today(),User__c = user1.Id,
                                IsUser__c=false,UserIdOrGroupId__c = grp.Id,DelegatedGroup__c =grp.Name), 'TestFactoryDefaults.AbsenceDefaults',true);
            
            String soqlQuery = EM013_Absence.getQueryBatchAbsences();
            List<Absence__c> absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
            Test.startTest();	
                SM006_ManageApprovalProcess.delegationProcessInApprovalStepsJson(absenceList,false);
            Test.stopTest();
        }
    }

}