/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  SM017_UploadFile test class
*/
@IsTest
public class SM017_UploadFileTest {
    static Id HorsCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Hors_Catalogue');
    static User testUser;
    static Account acc;
    static  Entity__c ent;
    static PurchaseOrder__c da;
    static ContentVersion cv ;
    static  Id conDocId ; 
    static  ContentDocumentLink cdl;
    static  ContentDocumentLink cdl2;
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            //insert Supplier
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert PurchaseOrder__c
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(	Supplier__c = acc.Id, RecordTypeId = HorsCatalogue_RECORDTYPEID , Entity__c = ent.Id), 
                                                             'TestFactoryDefaults.PurchaseOrderDefaults',true);
            
            cv = (ContentVersion)TestFactory.createSObject(new ContentVersion(Title='Test file' , PathOnClient ='Doc.pdf' 
                                                                              ,VersionData = Blob.valueOf('Test Content'),IsMajorVersion = true), 'TestFactoryDefaults.ContentVersionDefaults',true);
            
            
            
            conDocId =EM022_ContentDocument.getListContentVersionByIds(new Set<Id>{cv.Id})[0].ContentDocumentId;
            
            
            cdl = (ContentDocumentLink)TestFactory.createSObject(new ContentDocumentLink(LinkedEntityId = acc.Id ,ContentDocumentId =conDocId, shareType='V' ), 'TestFactoryDefaults.ContentDocumentLinkDefaults',true);
            
            cdl2 = (ContentDocumentLink)TestFactory.createSObject(new ContentDocumentLink(LinkedEntityId = da.Id ,ContentDocumentId =conDocId , shareType='V' ), 'TestFactoryDefaults.ContentDocumentLinkDefaults',true); 
            
        }
    } 
    
    @IsTest
    public static void getListContentDocumentTest(){
        System.runAs(testUser) {
            Test.startTest();
            String listContentDoc = SM017_UploadFile.getListContentDocument(da.Id, 'test');
            Test.stopTest();
            System.assertEquals(listContentDoc != '' , true );
        }   
    }
}