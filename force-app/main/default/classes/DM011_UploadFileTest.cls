/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @updated by D&A TECHNOLOGIES
 * @description DM011_UploadFile Test class
 */
@isTest
public class DM011_UploadFileTest {
    
    static User testUser;
    static   Account acc ;
    static ContentDocumentLink cdl , cdl2 , cdl3 ;
    static Id conDocId ,conDocId2 ,conDocId3 ;
    static Entity__c ent;
    static CostCenter__c cc;
    static PurchaseOrder__c da ;
    
    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
        System.runAs(testUser) {
            acc = (Account)TestFactory.createSObject(new Account(CurrencyIsoCode = 'MAD'), 'TestFactoryDefaults.AccountDefaults',true);
            
            ContentVersion cv = new ContentVersion();
            cv.Title = 'Test Document';
            cv.PathOnClient = 'TestDocument.pdf';
            cv.VersionData = Blob.valueOf('Test Content');
            cv.IsMajorVersion = true;
            Insert cv;
            //Get Content Documents
            conDocId =  DM022_ContentDocument.getListContentVersionByIds(new Set<Id>{cv.Id})[0].ContentDocumentId;          
            //Create ContentDocumentLink 
            cdl = New ContentDocumentLink();
            cdl.LinkedEntityId = acc.Id;
            cdl.ContentDocumentId = conDocId;
            cdl.shareType = 'V';
            Insert cdl;
            // inserting a Devis file related to Purhase Order 
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            cc =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id), 'TestFactoryDefaults.CostCenterDefaults',true);
            
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c( CostCenter__c =cc.Id ,Entity__c = ent.Id,
                                                                                  RecordTypeId = ObjectUtils.recordTypeIdByDevName( EM002_PurchaseOrder.SOBJECT_API_NAME , EM002_PurchaseOrder.HORS_CATALOGUE_RECORD_TYPE_DEV_NAME) ), 'TestFactoryDefaults.PurchaseOrderDefaults',true);
            ContentVersion cv2 = new ContentVersion();
            cv2.Title = 'Devis1';
            cv2.PathOnClient = 'DevisDocument.pdf';
            cv2.VersionData = Blob.valueOf('Test Content');
            cv2.IsMajorVersion = true;
            Insert cv2;
            //Get Content Documents
            conDocId2 =  DM022_ContentDocument.getListContentVersionByIds(new Set<Id>{cv2.Id})[0].ContentDocumentId;          
            //Create ContentDocumentLink 
            cdl2 = New ContentDocumentLink();
            cdl2.LinkedEntityId = da.Id;
            cdl2.ContentDocumentId = conDocId2;
            cdl2.shareType = 'V';
            Insert cdl2;
            // inserting a  Justificatif de dérogation File 
            ContentVersion cv3 = new ContentVersion();
            cv3.Title = ' Justificatif de dérogation';
            cv3.PathOnClient = ' Justificatif_de_dérogation.pdf';
            cv3.VersionData = Blob.valueOf('Test Content');
            cv3.IsMajorVersion = true;
            Insert cv3;
            //Get Content Documents
            conDocId3 =  DM022_ContentDocument.getListContentVersionByIds(new Set<Id>{cv3.Id})[0].ContentDocumentId;          
            //Create ContentDocumentLink 
            cdl3 = New ContentDocumentLink();
            cdl3.LinkedEntityId = da.Id;
            cdl3.ContentDocumentId = conDocId3;
            cdl3.shareType = 'V';
            Insert cdl3;
        }
    }
    
    
    @IsTest
    public static void  getListByNameTest() {
        //set up data
        String Name = 'Test Document';
        System.runAs(testUser) { 
            Test.startTest();
            List<ContentVersion> cvList = DM011_UploadFile.getListByName(acc.Id,Name);
            Test.stopTest();
            System.assertEquals(cvList.size(), 1); 
        }
    }
    
    @IsTest
    public static void  getListByLinkedEntityIdTest() {
        //set up data
        System.runAs(testUser) { 
            Test.startTest();
            List<ContentVersion> cvList = DM011_UploadFile.getListByLinkedEntityId(acc.Id);
            Test.stopTest();
            System.assertEquals(cvList.size(), 1); 
        }
    }
    @IsTest
    public static void getListDevisByIdTest() {
        System.runAs(testUser) { 
            Test.startTest();
            List<ContentVersion> cvList = DM011_UploadFile.getListDevisById(da.Id);
            Test.stopTest();
            System.assertEquals(cvList.size(), 1); 
        }
        
    }
    @IsTest
    public static void getListJustificationDerogationByIdTest() {
        System.runAs(testUser) { 
            Test.startTest();
            List<ContentVersion> cvList = DM011_UploadFile.getListJustificationDerogationById(da.Id);
            Test.stopTest();
            System.assertEquals(cvList.size(), 1); 
        }
        
    }
}