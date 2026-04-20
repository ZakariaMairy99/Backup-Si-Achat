/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
@isTest
public with sharing class GetSupplierM8RestTest {
    static User testUser;
    static{
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    public static void createRestContextRequest (WR006_RequestM8Wrapper reqPost){
        RestRequest request = new RestRequest();
        request.requestUri = '/services/apexrest/suppliers';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueof( JSON.serialize(reqPost) );
        RestContext.request = request;
    }
    
    @IsTest
    public static void  getFiltredSuppliersTest() {
        System.runAs(testUser) {
            TestFactory.createSObject(new Entity__c(Pays__c = 'MA'), 'TestFactoryDefaults.EntityeDefaults',true);
            TestFactory.createSObject(new Account(Country__c = 'MA'),'TestFactoryDefaults.AccountDefaults',true);
            
            WR006_RequestM8Wrapper reqPost= new WR006_RequestM8Wrapper();
            DateTime d = datetime.now();
            reqPost.fromDate = d.format('yyyy-MM-dd HH:mm:ss');
            createRestContextRequest(reqPost);

	    	Test.startTest();
                WR007_ResponseM8Wrapper rep = GetSupplierM8Rest.getFiltredSuppliers();
                System.assert(rep.Errors == null);
            Test.stopTest();
        }
    }

    @IsTest
    public static void  getFiltredSuppliersErrorCaseTest() {
        System.runAs(testUser) {
            WR006_RequestM8Wrapper reqPost= new WR006_RequestM8Wrapper();
            reqPost.fromDate = null;
            createRestContextRequest(reqPost);
	    	Test.startTest();
                WR007_ResponseM8Wrapper rep = GetSupplierM8Rest.getFiltredSuppliers();
                System.assert(rep.Errors.get(0).codeError == '0001');
            Test.stopTest();
        }
    }

    @IsTest
    public static void  getFiltredSuppliersNoDataFoundedTest() {
        System.runAs(testUser) {
            WR006_RequestM8Wrapper reqPost= new WR006_RequestM8Wrapper();
            DateTime d = datetime.now();
            reqPost.fromDate = d.format('yyyy-MM-dd HH:mm:ss');
            createRestContextRequest(reqPost);
	    	Test.startTest();
                WR007_ResponseM8Wrapper rep = GetSupplierM8Rest.getFiltredSuppliers();
                System.assert(rep.WhtFlatFile.FH.countOfDocuments == '0');
                System.assert(rep.BankFlatFile.FH.countOfDocuments == '0');
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void  checkRequestTest() {
        System.runAs(testUser) {
            WR006_RequestM8Wrapper reqPost = new WR006_RequestM8Wrapper();
            DateTime d = datetime.now();
            reqPost.fromDate = d.format('yyyy-MM-dd HH:mm:ss');
            
            //case1: pas d'erreur
            List<WR007_ResponseM8Wrapper.Error> err = GetSupplierM8Rest.checkRequest(reqPost);
            System.assert(err.size() == 0);

            //case2 : Error Code : 0001 fromDate == null
            reqPost.fromDate = null;
            List<WR007_ResponseM8Wrapper.Error> err1 = GetSupplierM8Rest.checkRequest(reqPost);
            System.assert(err1.get(0).codeError == '0001');

            //case3 : Error Code : 0002 invalide date
            reqPost.fromDate = 'INVALIDE DATE';
            List<WR007_ResponseM8Wrapper.Error> err2 = GetSupplierM8Rest.checkRequest(reqPost);
            System.assert(err2.get(0).codeError == '0002');
        }
    }
    
    @IsTest 
    public static void  whtFileMappingDH_Test() {
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(SupplierLanguage__c='FR',Tribunal__c='CASABLANCA',Country__c='MA'), 'TestFactoryDefaults.AccountDefaults',true);
            List<Account> lstAcc = EM001_Account.getListWithSupplierEntitiesByFilters('Id = \''+ acc.Id + '\'');
            WR007_ResponseM8Wrapper.DH_Wrapper dhWrapper = GetSupplierM8Rest.whtFileMappingDH(lstAcc.get(0));
            System.assert(dhWrapper != null);
        }
    }

    @IsTest
    public static void  whtFileMappingDHMultipleLanguages_Test() {
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(SupplierLanguage__c='AR;EN'), 'TestFactoryDefaults.AccountDefaults',true);
            List<Account> lstAcc = EM001_Account.getListWithSupplierEntitiesByFilters('Id = \''+ acc.Id + '\'');
            WR007_ResponseM8Wrapper.DH_Wrapper dhWrapper = GetSupplierM8Rest.whtFileMappingDH(lstAcc.get(0));
            System.assert(dhWrapper.language == 'AR');
        }
    }

    @IsTest
    public static void  whtFileMappingDL_Test() {
        System.runAs(testUser) {
            Entity__c ent =  (Entity__c)TestFactory.createSObject(new Entity__c(Pays__c = 'MA'), 'TestFactoryDefaults.EntityeDefaults',true);
    	    Account acc = (Account)TestFactory.createSObject(new Account(Country__c = 'MA'),'TestFactoryDefaults.AccountDefaults',true);
            List<Account> lstAcc = EM001_Account.getListWithSupplierEntitiesByFilters('Id = \''+ acc.Id + '\'');

            if(lstAcc.get(0).SupplierEntities__r != null && lstAcc.get(0).SupplierEntities__r.size() > 0){
                SupplierEntity__c suppEnt = lstAcc.get(0).SupplierEntities__r.get(0);
                WR007_ResponseM8Wrapper.DL_Wrapper dlWrapper = GetSupplierM8Rest.whtFileMappingDL(lstAcc.get(0) ,suppEnt);
                System.assert(dlWrapper != null);
            }else{
                //erreur dans le trigger d'account car il ne cree pas l'entiteFournisseur
                System.assert(false);
            }
        }
    }

    @IsTest
    public static void  bankFileMappingBC_Test() {
        System.runAs(testUser) {
            Account acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            List<Account> lstAcc = EM001_Account.getListWithSupplierEntitiesByFilters('Id = \''+ acc.Id + '\'');
            WR007_ResponseM8Wrapper.BC_Wrapper bcWrapper = GetSupplierM8Rest.bankFileMappingBC(lstAcc.get(0));
            System.assert(bcWrapper != null);
        }
    }

}