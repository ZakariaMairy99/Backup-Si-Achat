/** 
* @author  Team Test 
* @date Création 
* @description : Test class for the Data manger of the Entity
*/ 
@isTest
public with sharing class DM018_EntityTest {
    
    static User testUser;
    static  Entity__c entity ;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser){
            entity = (Entity__c)TestFactory.createSObject(new Entity__c(),'TestFactoryDefaults.EntityeDefaults',true);
        }
    } 
    
    @IsTest
    public static void  getListByPaysTest() {       
        System.runAs(testUser){
            Test.startTest();		
            List<Entity__c> EntityList = DM018_Entity.getListByPays(new Set<String>{entity.Pays__c});
            Test.stopTest();
            System.assertEquals(EntityList.size(), 1);
        }
    }
    @IsTest
    public static void  getListByPaysNullTest() {
        System.runAs(testUser){
            Test.startTest();		
            List<Entity__c> EntityList = DM018_Entity.getListByPays(null);
            Test.stopTest();
            System.assertEquals(EntityList == NULL, TRUE );
            
        }
    }
    @IsTest
    public static void getListByIdsTest(){
        System.runAs(testUser){
            Test.startTest();		
            List<Entity__c> EntityList = DM018_Entity.getListByIds(new Set<ID>{entity.Id});
            Test.stopTest();
            System.assertEquals(EntityList.size(), 1);
        }
    }
}