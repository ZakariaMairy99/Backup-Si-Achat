/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 */
@IsTest
public with sharing class SM014_ManagePermissionSetTest {
    static User testUser;
    static Id profId;
    static final String CIMA_PERMISSIONSET_ID = EM020_PermissionSet.getIdByName(EM020_PermissionSet.SI_ACHAT_CIMA);
    static final String MAROC_PERMISSIONSET_ID = EM020_PermissionSet.getIdByName(EM020_PermissionSet.SI_ACHAT_MAROC);
    static{
        profId =TestFactoryDefaults.getProfileAdminId();
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', profId);
        insert testUser;
    }

    @IsTest
    public static void  updateUserPermissionSetAssCimaToMoroccoTest() {
        System.runAs(testUser) {
            List<User> listUser = new List<User>();
            map<Id,User> oldMap = new map<Id,User>();
            
            User cimaUser = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='GA',IsActive=true), 'TestFactoryDefaults.UserDefaults',true);
            Id userId=cimaUser.Id;
            User changeUserToMorocco = ((List<User>)ObjectUtils.getRecordById('User', 'Id,Country__c,IsActive', new Set<Id>{userId})).get(0);
            changeUserToMorocco.Country__c = 'MA';
            update changeUserToMorocco;
         
            listUser.add(changeUserToMorocco);
            oldMap.put(cimaUser.Id,cimaUser);

            Test.startTest();
                SM014_ManagePermissionSet.updateUserPermissionSetAssignment(listUser,oldMap);
            Test.stopTest();
        }
    }

    @IsTest
    public static void  updateUserPermissionSetAssMoroccoToCimaTest() {
        System.runAs(testUser) {
            List<User> listUser = new List<User>();
            map<Id,User> oldMap = new map<Id,User>();
            
            User marocUser = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true), 'TestFactoryDefaults.UserDefaults',true);
            Id userId=marocUser.Id;
            User changeUserToCima = ((List<User>)ObjectUtils.getRecordById('User', 'Id,Country__c,IsActive', new Set<Id>{userId})).get(0);
            changeUserToCima.Country__c = 'GA';
            update changeUserToCima;
         
            listUser.add(changeUserToCima);
            oldMap.put(marocUser.Id,marocUser);

            Test.startTest();
                SM014_ManagePermissionSet.updateUserPermissionSetAssignment(listUser,oldMap);
            Test.stopTest();
        }
    }


    @IsTest
    public static void  addUserPermissionSetAssMarocTest() {
        System.runAs(testUser) {
            List<User> listUser = new List<User>();
            map<Id,User> newMap = new map<Id,User>();            
            User marocUser = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='MA',IsActive=true), 'TestFactoryDefaults.UserDefaults',true);
            listUser.add(marocUser);
            newMap.put(marocUser.Id,marocUser);
            
            Map<Id,PermissionSetAssignment> mapMarocPerSetAssByUsrId = 
                    EM021_PermissionSetAssignment.getMapPerSetAssByUsrId(MAROC_PERMISSIONSET_ID,new Set<Id>{marocUser.Id});
            if(mapMarocPerSetAssByUsrId.size()>0){
                delete mapMarocPerSetAssByUsrId.values();
            }

            Test.startTest();
                SM014_ManagePermissionSet.addUserPermissionSetAssignment(listUser,newMap);
            Test.stopTest();
        }
    }

    @IsTest
    public static void  addUserPermissionSetAssCimaTest() {
        System.runAs(testUser) {
            List<User> listUser = new List<User>();
            map<Id,User> newMap = new map<Id,User>();            
            User cimaUser = (User)TestFactory.createSObject(new User(ProfileId = profId,Country__c='GA',IsActive=true), 'TestFactoryDefaults.UserDefaults',true);
            listUser.add(cimaUser);
            newMap.put(cimaUser.Id,cimaUser);
            Map<Id,PermissionSetAssignment> mapCimaPerSetAssByUsrId = 
                    EM021_PermissionSetAssignment.getMapPerSetAssByUsrId(CIMA_PERMISSIONSET_ID,new Set<Id>{cimaUser.Id});
            if(mapCimaPerSetAssByUsrId.size()>0){
                delete mapCimaPerSetAssByUsrId.values();
            }

            Test.startTest();
                SM014_ManagePermissionSet.addUserPermissionSetAssignment(listUser,newMap);
            Test.stopTest();
        }
    }
}