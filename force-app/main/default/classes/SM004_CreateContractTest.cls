/**
* @author D&A TECHNOLOGIES
* @date Création 
*/
@isTest
public class SM004_CreateContractTest {
    
    static User testUser;
    static Account acc ;
    static Entity__c ent ;
    static Contract__c con ;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
            System.runAs(testUser) {
                //insert acc
                acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
                //insert entity
                ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
                //insert contract
                con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id), 'TestFactoryDefaults.ContratDefaults',true);
            }
    
        
        
    }
    
    @IsTest
    public static void  effectiveDateProcessingTest() {
        //set up test data
        System.runAs(testUser) {
            con.ExpirationDate__c = (date.newInstance(2022,24,31)).addYears(5);
            ObjectUtils.updateByPassingValidation(con);
            Test.startTest();
            SM004_CreateContract.effectiveDateProcessing(new List<Contract__c>{con});
            Test.stopTest();
            System.assertEquals(con.EffectiveStartDate__c != null, true); 
            System.assertEquals(con.EffectiveEndDate__c != null, true);           
        }
    }
    
    @IsTest
    public static void  CalculateNombreOfDaysBetweenStartDateAndExpirationDateTest() {
        //set up test data
        System.runAs(testUser) {
            Test.startTest();
            SM004_CreateContract.CalculateNombreOfDaysBetweenStartDateAndExpirationDate(new List<Contract__c>{con});
            Test.stopTest();
            System.assertEquals(con.NbreOfDaysBetweenStartDateAndExpiration__c != null, true);           
        }
    }
    
}