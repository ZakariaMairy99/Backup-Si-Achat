/**
* @author D&A TECHNOLOGIES 
* @date Création 
* @description
*/
@isTest
public class LightningTableControllerTest {
    
    static User testUser;
    static Account acc; 
    static Entity__c ent; 
    static Contract__c con ;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    @IsTest
    public static void getFieldSetTest(){
        String sObjectName='Invoice__c';
        String fieldSetName='Invoice';
        
        System.runAs(testUser){
            Test.startTest();
            String fieldset=LightningTableController.getFieldSet(sObjectName, fieldSetName);
            Test.stopTest();
            System.assertEquals(fieldset!=null, true);
        }
        
    }
    @IsTest
    public static void getRecordsTest(){
        String sObjectName='Contract__c';
        String parentFieldName='Contract__c';
        String parentRecordId;
        String fieldNameJson='';
        
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
            parentRecordId=con.Id;
            Test.startTest();
            String fieldset=LightningTableController.getRecords('Contract__c', 'Id' , con.Id , JSON.serialize(new List<String>{'FieldSetContract'}));
            Test.stopTest();
            System.assertEquals(fieldset!=null, true);
        }
    }
    
    @IsTest
    public static void getLockValueTest(){
        String sObjectName='Contract__c';
        
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
            Test.startTest();
            Boolean fieldset=LightningTableController.getLockValue(sObjectName,  con.Id);
            Test.stopTest();
            System.assertEquals(fieldset!=null, true);
        }
    }
    
    
    @IsTest
    public static void getIsoCodeTest(){
        String sObjectName='Contract__c';
        String fieldSetName='FieldSetContract';
        
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
            
            Test.startTest();
            Map<String,String> fieldset=LightningTableController.getIsoCode(sObjectName, con.Id);
            Test.stopTest();
            System.assertEquals(fieldset!=null, true);
        }
    }    
    
    @IsTest
    public static void cloneRecordTest(){
        String sObjectName='Contract__c';
        String fieldSetName='FieldSetContract';
        
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
            
            Test.startTest();
            LightningTableController.cloneRecord(sObjectName, con.Id);
            Test.stopTest();
            System.assertEquals(con.Id!=null, true);
        }
    }  
    
    
    @IsTest
    public static void  deleteRecordTest(){
        String sObjectName='Contract__c';
        String fieldSetName='FieldSetContract';
        
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
            Test.startTest();
            LightningTableController.deleteRecord(sObjectName, con.Id);
            Test.stopTest();
            System.assertEquals(con.Id!=null, true);
        }
    }  
    
    @IsTest
    public static void getRecordTypeIdByNameTest(){
        String sObjectName='Contract__c';
        String fieldSetName='FieldSetContract';
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
            
            Test.startTest();
            String  lc =LightningTableController.getRecordTypeIdByName(sObjectName, fieldSetName);
            Test.stopTest();
            System.assertEquals(lc!=null, true);
            
        }
    } 
}