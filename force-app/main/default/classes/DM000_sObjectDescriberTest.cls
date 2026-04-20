/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  DM000_sObjectDescriberTest test class
*/
@isTest
public class DM000_sObjectDescriberTest {
    
    
    static User testUser;
    static DM000_sObjectDescriber.Pair pair  ;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
		pair = new DM000_sObjectDescriber.Pair();
       	pair.key = 'test';
        pair.val = 'test';

    } 
    @isTest
    public static void getFieldsListForTest(){   
        String sObjectName = 'Invoice__c';
        System.runAs(testUser) {
            
            Test.startTest();
            List<String> Invoices=DM000_sObjectDescriber.getFieldsListFor(sObjectName);
            Test.stopTest();
            
            System.assert(Invoices.size()>0);
            
        }}
    
    
    @isTest
    public static void deleteRecordTest(){   
        String sObjectName = 'PurchaseOrder__c';
        
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //code tva 
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME , 'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Set<Id> record = new Set<Id>() ;
            record.add(da.Id);
            Test.startTest();
            DM000_sObjectDescriber dm  =new DM000_sObjectDescriber();
            DM000_sObjectDescriber.deleteRecord(sObjectName,record);
            Test.stopTest();
            System.assertEquals(record.size() , 1);
            
        }
        
    }
    
    @isTest
    public static void insertFunctTest(){   
        String sObjectName = 'PurchaseOrder__c';
        
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //code tva 
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME , 'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',false);
            Test.startTest();
            DM000_sObjectDescriber dm=new DM000_sObjectDescriber();
            DM000_sObjectDescriber.insertRecord(new List<sObject>{da});
            Test.stopTest();
            
        }
        
    }
    
    @isTest
    public static void generiqueFunctionsTest(){
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //code tva 
            CostCenter__c cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            
            PurchaseOrder__c da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                                   RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME , 'Demande_D_achat_Avec_Catalogue') ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            Boolean lockedBool = DM000_sObjectDescriber.getLockValue('PurchaseOrder__c',da.Id);
            System.assertEquals(lockedBool, false);

            Map<String,String> mapIso = DM000_sObjectDescriber.getIsoCode('PurchaseOrder__c',da.Id);
            System.assert(mapIso.size()>0);

            Object obj = DM000_sObjectDescriber.getRecordByIdAndObjApiName(da.Id,'PurchaseOrder__c');
            System.assert(obj!=null);

            List<sObject> lstobj1 = DM000_sObjectDescriber.lookUpSearch(null,'PurchaseOrder__c',null,da.Id,'Id,Name');
            System.assert(lstobj1.size()>0);

            List<sObject> lstobj2 = DM000_sObjectDescriber.lookUpSearch('DA','PurchaseOrder__c','CreatedDate = TODAY','','Id,Name');
            System.assert(lstobj2.size()>0);

            List<sObject> lstApp = DM000_sObjectDescriber.getApprovalProcessStepsByStatus('PurchaseOrder__c',EM002_PurchaseOrder.STATUS_BEING_CREATED);
            System.assert(lstApp.size()>0);

            List<sObject> lstRecords = DM000_sObjectDescriber.getRecordsByFiltredFieldId('PurchaseOrder__c','Id,Name','Id',new Set<Id>{da.Id});
            System.assert(lstRecords.size()>0);

            List<sObject> lstRecordsStatus = DM000_sObjectDescriber.getPendingApprovalObjectRecords('PurchaseOrder__c',EM002_PurchaseOrder.STATUS_BEING_CREATED);
            System.assert(lstRecordsStatus.size()>0);

            SObject recordObj = DM000_sObjectDescriber.getobjectRolledBacked(da.Id);
            System.assert(recordObj!= null);

        }
    }
     @isTest
    public static void getPendingApprovalObjectRecordsByCurrentUserIdTest(){
        String sObjectName = 'Account';
         System.runAs(testUser) {
             Account acc = (Account)TestFactory.createSObject(new Account(Status__c = EM001_Account.STATUS_BEING_CREATED), 'TestFactoryDefaults.AccountDefaults',true);
        acc.TECH_ApprovalsID__c = testUser.Id;
        acc.Status__c = EM001_Account.STATUS_BEING_VALIDATED;
        ObjectUtils.updateByPassingValidation(acc);
        List<sObject> sobjs=DM000_sObjectDescriber.getPendingApprovalObjectRecordsByCurrentUserId( sObjectName , EM001_Account.STATUS_BEING_VALIDATED );
         }
    }
  
}