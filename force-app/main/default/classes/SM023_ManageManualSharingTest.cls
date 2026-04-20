/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class SM023_ManageManualSharingTest {
    static User testUser;
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void provideAccessToAdminTest() {
        //dans le cas d'admin on peut pas lui donner un access inferieur 
        System.runAs(testUser){
            Absence__c con = (Absence__c)TestFactory.createSObject(new Absence__c(), 'TestFactoryDefaults.AbsenceDefaults',true);
            Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();
            mapSetGrantedToIdsByRecordId.put(con.Id, new Set<Id>{testUser.Id});
            Test.startTest();	
                SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
                List<Absence__Share>  listABs =[SELECT Id,AccessLevel FROM Absence__Share WHERE ParentId =:con.Id AND UserOrGroupId =:testUser.Id]; 
                Boolean isEditAccess = false;
                for(Absence__Share absShare : listABs){
                    if(absShare.AccessLevel == 'Edit'){
                        isEditAccess = true;
                    }
                }
                System.assertEquals(isEditAccess, false);
            Test.stopTest();
        } 
    }
     
    
    @IsTest
    public static void provideAccessToMultipleRecordsOfTheSameObjTest() {
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
            Absence__c[] absList =  (Absence__c[])TestFactory.createSObjectList(new Absence__c(),2,'TestFactoryDefaults.AbsenceDefaults',true);
            Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();
            for(Absence__c abs : absList){
                mapSetGrantedToIdsByRecordId.put(abs.Id, new Set<Id>{siAchatUser.Id});
            }
            
            Test.startTest();	
                SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
                List<Absence__Share>  listABs =[SELECT Id,AccessLevel FROM Absence__Share WHERE ParentId =:absList.get(0).Id AND UserOrGroupId =:siAchatUser.Id]; 
                Boolean isEditAccess = false;
                for(Absence__Share absShare : listABs){
                    if(absShare.AccessLevel == 'Edit'){
                        isEditAccess = true;
                    }
                }
                System.assertEquals(isEditAccess, true);
            Test.stopTest();
        } 
    }

    
    @IsTest
    public static void provideAccessToStandardObjRecordTest() {
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();
            mapSetGrantedToIdsByRecordId.put(acc.Id,new Set<Id>{siAchatUser.Id});
            
            Test.startTest();	
                SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
                List<AccountShare>  listAcc =[SELECT Id,AccountAccessLevel FROM AccountShare WHERE AccountId =:acc.Id AND UserOrGroupId =:siAchatUser.Id]; 
                Boolean isEditAccess = false;
                for(AccountShare accShare : listAcc){
                    if(accShare.AccountAccessLevel == 'Edit'){
                        isEditAccess = true;
                    }
                }
                System.assertEquals(isEditAccess, true);
            Test.stopTest();
        } 
    }
    
    @IsTest
    public static void provideAccessReceptionCaseTest() {
        System.runAs(testUser){
            User siAchatUser = TestFactoryDefaults.createUserUsingProfileName('SI_ACHAT_User','SI_Achat_Achat');
            insert siAchatUser;
      
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Reception__c rec = (Reception__c)TestFactory.createSObject(new Reception__c(CurrencyIsoCode='MAD',purchaseOrder__c = da.Id ),
                                                                                         'TestFactoryDefaults.ReceptionDefaults',true);
      
            Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();
            mapSetGrantedToIdsByRecordId.put(rec.Id,new Set<Id>{siAchatUser.Id});
            
            Test.startTest();	
                SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
                List<PurchaseOrder__Share>  listPo =[SELECT Id,AccessLevel FROM PurchaseOrder__Share WHERE ParentId =:da.Id AND UserOrGroupId =:siAchatUser.Id]; 
                Boolean isEditAccess = false;
                for(PurchaseOrder__Share recShare : listPo){
                    if(recShare.AccessLevel == 'Edit'){
                        isEditAccess = true;
                    }
                }
                System.assertEquals(isEditAccess, true);
            Test.stopTest();
        } 
    }
    
    @IsTest
    public static void provideAccessReceptionCaseToAdminTest() {
        System.runAs(testUser){
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Reception__c rec = (Reception__c)TestFactory.createSObject(new Reception__c(CurrencyIsoCode='MAD',purchaseOrder__c = da.Id ),
                                                                                         'TestFactoryDefaults.ReceptionDefaults',true);
      
            Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();
            mapSetGrantedToIdsByRecordId.put(rec.Id,new Set<Id>{testUser.Id});
            
            Test.startTest();	
                SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
                List<PurchaseOrder__Share>  listPo =[SELECT Id,AccessLevel FROM PurchaseOrder__Share WHERE ParentId =:da.Id AND UserOrGroupId =:testUser.Id]; 
                Boolean isEditAccess = false;
                for(PurchaseOrder__Share recShare : listPo){
                    if(recShare.AccessLevel == 'Edit'){
                        isEditAccess = true;
                    }
                }
                System.assertEquals(isEditAccess, false);
            Test.stopTest();
        } 
    }
    
    @IsTest
    public static void checkAcessCustomObjTest() {
        System.runAs(testUser){
            Map<Id,List<sObject>> mapShareRecordByRecordId = new Map<Id,List<sObject>>();
            Absence__c con = (Absence__c)TestFactory.createSObject(new Absence__c(), 'TestFactoryDefaults.AbsenceDefaults',true);
            List<Absence__Share>  listABs =[SELECT Id,AccessLevel,UserOrGroupId FROM Absence__Share WHERE ParentId =:con.Id AND UserOrGroupId =:testUser.Id]; 

            mapShareRecordByRecordId.put(con.Id, listABs);
            Test.startTest();	
                Boolean result = SM023_ManageManualSharing.checkAcess('Absence__Share' ,con.Id ,testUser.Id ,mapShareRecordByRecordId);
                System.assertEquals(result, false);
            Test.stopTest();
        } 
    }

    @IsTest
    public static void checkAcessStandardObjTest() {
        System.runAs(testUser){
            Map<Id,List<sObject>> mapShareRecordByRecordId = new Map<Id,List<sObject>>();
            Account con = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            List<AccountShare>  listABs =[SELECT Id,AccountAccessLevel,UserOrGroupId FROM AccountShare WHERE AccountId =:con.Id AND UserOrGroupId =:testUser.Id]; 

            mapShareRecordByRecordId.put(con.Id, listABs);
            Test.startTest();	
                Boolean result = SM023_ManageManualSharing.checkAcess('AccountShare' ,con.Id ,testUser.Id ,mapShareRecordByRecordId);
                System.assertEquals(result, false);
            Test.stopTest();
        } 
    }
}