/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  ObjectUtils test class
*/
@isTest
public class ObjectUtilsTest {
    
    static Id AvecCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Avec_Catalogue');
    static Id avecCatalogue_PurchasingLine_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchasingLine__c', 'PurchasingLineWithCatalog');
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
    public static void  dateTest() {
        
        System.runAs(testUser){
            Date d=Date.newInstance(1960, 2, 17);
            Test.startTest();
            String sd = ObjectUtils.formatDate(d);
            Test.stopTest();    
            System.assertEquals(sd, '17/02/1960');
        }
    }
    
    @IsTest
    public static void  formatNumberTest() {
        
        System.runAs(testUser){
            Integer n =9;
            Test.startTest();
            String sd = ObjectUtils.formatNumber(n);
            Test.stopTest();    
            System.assertEquals(sd, '09');
        }
    }
    @IsTest
    public static void  getRecordTypeDevlopperNameByIdTest() {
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
            String  lc =ObjectUtils.getRecordTypeDevlopperNameById(con.Name, con.RecordTypeId);
            Test.stopTest();
            System.assertEquals(lc,null);
            
        }
    }
    
     @IsTest
    public static void  getChangedFieldsApiNamesTest() {
        String sObjectName='Contract__c';
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
            SObject newObj= con;
            Sobject oldObj=ent ; 
            String SobjectApiName='Contract__c';
            Test.startTest();
            Map<String,String> lc =ObjectUtils.getChangedFieldsApiNames(SobjectApiName, oldObj, newObj);
            Test.stopTest();
        }
    }

  
    
     @IsTest
    public static void  getPickListValuesIntoListTest() {
        String sObjectName='Contract__c';
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
 
            String SobjectApiName='Contract__c';
            String field='CountLine__c';
            Test.startTest();
            List<String> lc =ObjectUtils.getPickListValuesIntoList(SobjectApiName, field);
            Test.stopTest();
            List<String>test =new List<String>{};
            System.assertEquals(lc,test);
            
        }
    }

    
        @IsTest
    public static void  getFieldSetByFSLabelTest() {
        String sObjectName='Contract__c';
        System.runAs(testUser){
            //insert acc
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id , ContractUser1__c=testUser.Id),
                                                         'TestFactoryDefaults.ContratDefaults',true);
 
            String SobjectApiName='Contract__c';
            String field='CountLine__c';
            Test.startTest();
            Schema.FieldSet lc =ObjectUtils.getFieldSetByFSLabel(SobjectApiName, field);
            Test.stopTest();
            System.assertEquals(lc,null);
            
        }
    }

}