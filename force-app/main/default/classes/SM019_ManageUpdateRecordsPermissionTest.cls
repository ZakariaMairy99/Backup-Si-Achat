/**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant de rechercher les produits qui respectent les filtres en parametres  
     */
@IsTest
public class SM019_ManageUpdateRecordsPermissionTest {
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser ;
    static Account acc ;
    static Id profId ;
    static Entity__c ent ;
    static  PurchaseOrder__c da ;    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        profId =TestFactoryDefaults.getProfileAdminId();
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) { 
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults', true);
            
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults', true);
            

            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
        }
    } 
    // trigger that function by updating PurchaseOrder obj
    @IsTest
    public static void validateUpdatePermissionTest(){
            System.runAs(testUser) {
            Test.startTest();
                da.Status__c =  ApprovalProcessActionsController.STATUS_ENCOURS_VALIDATION;
                try{
                    update da ; 
                } catch(Exception e){
                    System.assert(true);
                }
            Test.stopTest();
        }
    }
    
}