@isTest
public class SM022_ObjectCloneTest {
    
    static Account acc = new Account();
    static Entity__c ent = new Entity__c();
    static Contract__c con = new Contract__c();
    static User testUser;
    static PurchaseOrder__c da ; 
    static VATCode__c tva ; 
    static OrderForm__c ord ; 
    static PurchasingLine__c[] pl;
    static Id avecCatalogue_PurchasingLine_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchasingLine__c', 'PurchasingLineWithCatalog');

    static{
        //Create a user with admin profile
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest
    static void getFieldsBySetTest() {
        System.runAs(testUser){
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            //insert contract
            con = (Contract__c)TestFactory.createSObject(new Contract__c(NomFournisseur__c = acc.Id, Entity__c = ent.Id,Status__c=EM008_Contract.APPROAVAL_STATUS_BEING_CREATED), 'TestFactoryDefaults.ContratDefaults',true);
            
            Test.startTest(); 
            Id cn=SM022_ObjectClone.getFieldsBySet(con.id);
            
            System.assertEquals(true,cn!=null);
            Test.stopTest(); 
        }}
        
    @IsTest
    static void getFieldsBySetPOCaseTest() {
        System.runAs(testUser){
            acc = (Account)TestFactory.createSObject(new Account(), 'TestFactoryDefaults.AccountDefaults',true);
            //insert entity
            ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
            
            Id AvecCatalogue_RECORDTYPEID = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_D_achat_Avec_Catalogue');

            //insert purchaseOrder
            da = (PurchaseOrder__c)TestFactory.createSObject(new PurchaseOrder__c(RecordTypeId = AvecCatalogue_RECORDTYPEID,Status__c='En cours de création', Entity__c = ent.Id), 
                                                                                      'TestFactoryDefaults.PurchaseOrderDefaults',true);
            CostCenter__c cc1 =  (CostCenter__c)TestFactory.createSObject(new CostCenter__c(Entite__c =  ent.Id ,CostCenterCode__c='11OA99',Name='11OTAC - (TEST)' ), 'TestFactoryDefaults.CostCenterDefaults',true);
           
            
            PurchaseFamilyCode__c pfc =  (PurchaseFamilyCode__c)TestFactory.createSObject(new PurchaseFamilyCode__c(EntityCode__c = ent.Id , Name='12049901 - IT Consulting - Project' ), 'TestFactoryDefaults.PurchaseFamilyCodeDefaults',true);
            
            Budget__c bud1 =  (Budget__c)TestFactory.createSObject(new Budget__c( CostCenter__c = cc1.Id , BudgetAmount__c = 5000000 ,
                                                                                 Entity__c= ent.Id ,PurchaseFamilyCode__c=pfc.Id, Year__c = '2020' ), 'TestFactoryDefaults.BudgetDefaults',true);
            
            
            AssetCode__c asset = (AssetCode__c)TestFactory.createSObject(new AssetCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.AssetCodeDefaults',true);
            //code tva 
            VATCode__c tva =  (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);

            //insert purchase Line 
            PurchasingLine__c pl =  (PurchasingLine__c)TestFactory.createSObject(new PurchasingLine__c(PurchaseOrder__c = da.Id ,Budget__c=bud1.Id ,CostCenter__c = cc1.Id ,TVACode__c = tva.Id
                                                                                                               , PurchaseFamilyCode__c=pfc.Id,Entity__c = ent.Id , RecordTypeId = avecCatalogue_PurchasingLine_RECORDTYPEID),
                                                                                         'TestFactoryDefaults.PurchasingLineDefaults',true);
            Test.startTest(); 
            Id cn=SM022_ObjectClone.getFieldsBySet(da.id);
            
            System.assertEquals(true,cn!=null);
            Test.stopTest(); 
        }}
}