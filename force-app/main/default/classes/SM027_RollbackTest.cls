/**
* @File Name        :  SM027Rollback
* @Description      :  Service Manager 027 test class
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
**/

@isTest
public class SM027_RollbackTest {
    static Account acc = new Account();
    static Entity__c ent = new Entity__c();
    static Contract__c con = new Contract__c();
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    static void getFieldsBySet() {
        System.runAs(testUser){
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id,Status__c=EM008_Contract.APPROAVAL_STATUS_BEING_CREATED), 'TestFactoryDefaults.ContratDefaults',true);  
            Test.startTest();
            Boolean cn=SM027_Rollback.getobjectRolledBacked(con.id);
            Test.stopTest();
            System.assertEquals(cn,false);
            
        } 
    }
    
    @IsTest
    static void getobjectRolledBacked() {
        System.runAs(testUser){
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id,Status__c=EM008_Contract.APPROAVAL_STATUS_BEING_CREATED), 'TestFactoryDefaults.ContratDefaults',true);  
            con.Status__c = EM008_Contract.APPROAVAL_STATUS_BEING_APPROVED;
            ObjectUtils.updateByPassingValidation(con);
            Test.startTest();
            Boolean cn=SM027_Rollback.getobjectRolledBacked(con.id);
            Test.stopTest();
            System.assertEquals(cn,true);
            
        } 
    }
}