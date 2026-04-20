/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description ApprovalProcessActionsController test class
*/
@IsTest
public class DM022_ContentDocumentTest {
    static User user;
    static Id profId , conDocId ;
    static Account acc ;
    static ContentVersion cv ;
    static  ContentDocumentLink cdl ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        
        profId =TestFactoryDefaults.getProfileAdminId();
        user = (User)TestFactory.createSObject(new User(ProfileId = profId , Country__c='MA',IsActive=true ,  Username ='testCalss@test.com' ), 'TestFactoryDefaults.UserDefaults',true);
        System.runAs(user) {
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            
            cv = (ContentVersion)TestFactory.createSObject(new ContentVersion(Title='Test file' , PathOnClient ='Doc.pdf' 
                                                                              ,VersionData = Blob.valueOf('Test Content'),IsMajorVersion = true), 'TestFactoryDefaults.ContentVersionDefaults',true);
            
            conDocId = DM022_ContentDocument.getListContentVersionByIds(new Set<Id>{cv.Id})[0].ContentDocumentId;
            
            cdl = (ContentDocumentLink)TestFactory.createSObject(new ContentDocumentLink(LinkedEntityId = acc.Id ,ContentDocumentId =conDocId , shareType='V' ), 'TestFactoryDefaults.ContentDocumentLinkDefaults',true);
        }
    }
        
        @IsTest
        public static void  getListByIdsTest() {
            
            System.runAs(user) {
                Test.startTest();
                List<ContentVersion> cvList = DM022_ContentDocument.getListByIds( new Set<Id>{conDocId} , 'Test file');
                Test.stopTest();
                System.assertEquals(cvList.size() , 1); 
            }
        }
        @IsTest
        public static void  getListByIdTest() {
            
            System.runAs(user) {
                Test.startTest();
                List<ContentVersion> cvList = DM022_ContentDocument.getListById( new Set<Id>{conDocId});
                Test.stopTest();
                System.assertEquals(cvList.size() , 1); 
            }
        }
        
        @IsTest
        public static void  getListByIds2Test() {
            
            System.runAs(user) {
                Test.startTest();
                List<ContentVersion> cvList = DM022_ContentDocument.getListByIds( new Set<Id>{conDocId});
                Test.stopTest();
                System.assertEquals(cvList.size() , 1); 
            }
        }
        
        @IsTest
        public static void  getListContenDocumentLinkByIdsTest() {
            
            System.runAs(user) {            
                Test.startTest();
                List<ContentDocumentLink> res  = DM022_ContentDocument.getListContenDocumentLinkByIds(acc.Id);
                Test.stopTest();
                System.assertEquals(res.size() , 1); 
            }
        }
        
        @IsTest
        public static void   getMetadaFileUploadTest() {
            
            System.runAs(user) {
                Test.startTest();
                List<DA_UploadFile__mdt>  res  = DM022_ContentDocument.getMetadaFileUpload('MA' , 'Account' , 'Administrateur Système,SI_Achat_Comptabilité,SI_Achat_Direction,SI_Achat_Achat');
                Test.stopTest();
                System.assertEquals(res.size() > 1 , true); 
            }
        }
        @IsTest
        public static void   getMetadaFileUploadByOBjectTest() {
            
            System.runAs(user) {
                Test.startTest();
                List<DA_UploadFile__mdt>  res  = DM022_ContentDocument.getMetadaFileUploadByOBject( 'Account' , 'Administrateur Système,SI_Achat_Comptabilité,SI_Achat_Direction,SI_Achat_Achat');
                Test.stopTest();
                System.assertEquals(res.size() > 1 , true); 
            }
        }
        
        @IsTest
        public static void   getListByCreatedByTest() {
            
            System.runAs(user) {
                Test.startTest();
                List<ContentVersion>  res  = DM022_ContentDocument.getListByCreatedBy(user.Id);
                Test.stopTest();
                System.assertEquals(res.size()   , 1); 
            }
        }
        
        @IsTest
        public static void   getListContenDocumentLinkByLinkedEntityIdsTest() {
            System.runAs(user) {
                Test.startTest();
                List<ContentDocumentLink>  res  = DM022_ContentDocument.getListContenDocumentLinkByLinkedEntityIds(new Set<Id>{acc.Id});
                Test.stopTest();
                System.assertEquals(res.size()   , 1); 
            }
        }
        @IsTest
        public static void   getListContenDocumentLinkOfScannedInvoicesTest() {
            System.runAs(user) {
                Test.startTest();
                List<ContentDocumentLink>  res  = DM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices();
                Test.stopTest();
                System.assertEquals(res.size()   , 0); 
            }
        }
        @IsTest
        public static void   getListContenDocumentLinkOfScannedInvoicesRelatedFactureCaisseTest() {
            System.runAs(user) {
                Test.startTest();
                List<ContentDocumentLink>  res  = DM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices(true);
                Test.stopTest();
                System.assertEquals(res.size()   , 0); 
            }
        }
        // public static String getProfilName
        @IsTest
        public static void   getProfilNameTest() {
            System.runAs(user) {
                Test.startTest();
                String  profileName  = DM022_ContentDocument.getProfilName();
                Test.stopTest();
                System.assertEquals( profileName != ''  , true); 
            }
        }
    }