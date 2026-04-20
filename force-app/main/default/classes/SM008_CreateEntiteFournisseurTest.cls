/** 
* @author Team Test
* @date Création 
* @description : Test class for theService class for Creation of Entite du fournisseur 
*/
@IsTest
public class SM008_CreateEntiteFournisseurTest {
    static User testUser;
    static  Entity__c ent ;
    static Account acc ;
    
        static{
            testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
            insert testUser;
            System.runAs(testUser){
                //insert entity
                ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
                //insert fournisseur local         
                acc = (Account)TestFactory.createSObject(new Account(Country__c = 'MA'),'TestFactoryDefaults.AccountDefaults',true);
            }
        } 
    

    @IsTest
    public static void createEnititeFournisseurTest(){
        System.runAs(testUser){
            Test.startTest();
            SM008_CreateEntiteFournisseur.createEnititeFournisseur(new List<Account>{acc});
            Test.stopTest();    
        }
        
    }
    
    @IsTest
    public static void getCountryFromUserTest(){
        System.runAs(testUser){
            Test.startTest();
            SM008_CreateEntiteFournisseur.getCountryFromUser(new List<Account>{acc});
            Test.stopTest();
            System.assertEquals(testUser.Country__c ==  acc.Country__c   , true);
            
        }
        
    }
}