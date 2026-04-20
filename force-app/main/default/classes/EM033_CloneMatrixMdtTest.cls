/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description Test  Entity Manager 033 - Gestion des requêtes sur le customMetaData CloneMatrix
*/

@isTest 
public class EM033_CloneMatrixMdtTest {
    static User testUser;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    public static void getObjectChildTest(){
        System.runAs(testUser) { 
            String clone='Contract__c';
            Test.startTest();
            CloneMatrix__mdt cln=EM033_CloneMatrixMdt.getRecordByObjParent(clone); 
            Test.stopTest();
            System.assertEquals(cln.ObjectChild__c,'ContractLine__c');
        }
    }
    
}