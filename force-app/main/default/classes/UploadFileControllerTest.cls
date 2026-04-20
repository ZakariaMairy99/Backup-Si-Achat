/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  UploadFileController test class
*/
@IsTest
public class UploadFileControllerTest {
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser , user;
    static  Account acc ;
    static  Entity__c ent ;
    static PurchaseOrder__c da ;
    static ContentVersion cv ;  
    static Id conDocId ;
    static ContentDocumentLink cdl ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        Id  profId =TestFactoryDefaults.getProfileAdminId();
        
        user = (User)TestFactory.createSObject(new User(ProfileId = profId , Country__c='MA',IsActive=true ,  Username ='testUSer@test.com' ), 'TestFactoryDefaults.UserDefaults',true);
        System.runAs(user) {
            //insert Supplier
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                                              'TestFactoryDefaults.PurchaseOrderDefaults',true);
            
            cv = (ContentVersion)TestFactory.createSObject(new ContentVersion(Title='Test file' , PathOnClient ='Doc.pdf' 
                                                                                             ,VersionData = Blob.valueOf('Test Content'),IsMajorVersion = true), 'TestFactoryDefaults.ContentVersionDefaults',true);
            
            
            
            conDocId = EM022_ContentDocument.getListContentVersionByIds(new Set<Id>{cv.Id})[0].ContentDocumentId;
            
            cdl = (ContentDocumentLink)TestFactory.createSObject(new ContentDocumentLink(LinkedEntityId = acc.Id ,ContentDocumentId =conDocId , shareType='V' ), 'TestFactoryDefaults.ContentDocumentLinkDefaults',true);
            
            
        }
    } 
    
    // List<WR008_UploadFileWrapper> getFiles( Id recordId, String objectApiName )
    @IsTest
    public static void getFilesTest(){
        
        System.runAs(user) {
            Test.startTest();
           		List<WR008_UploadFileWrapper> fileWrapp = UploadFileController.getFiles(acc.Id , 'Account');
            Test.stopTest();
            System.assertEquals(fileWrapp != null , true);

        }   
    }
	//WR008_UploadFileWrapper renameLastFileToMatchMdt( Id recordId, String objectApiName, WR008_UploadFileWrapper fileWrapper )
	@IsTest
    public static void renameLastFileToMatchMdtTest(){
        
        System.runAs(user) {
            Test.startTest();
           	List<WR008_UploadFileWrapper> fileWrapp = UploadFileController.getFiles(acc.Id , 'Account');
           	WR008_UploadFileWrapper res = UploadFileController.renameLastFileToMatchMdt(acc.Id , 'Account' , fileWrapp[0]);
            Test.stopTest();
            System.assertEquals(res != null , true);

        }   
    }   
}