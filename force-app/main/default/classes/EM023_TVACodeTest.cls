//D&A TECHNOLOGIES
//in progress
@isTest
public class EM023_TVACodeTest {
	
	static User testUser;
    static Entity__c ent ;
    static VATCode__c tva ;
    static  VATCode__c defaultTvaCode ;
    static{
        //Create a user with admin profile
    	System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
       	System.runAs(testUser) {
             //insert entity
        	ent =  (Entity__c)TestFactory.createSObject(new Entity__c(), 'TestFactoryDefaults.EntityeDefaults',true);
        	//insert tva code
        	tva = (VATCode__c)TestFactory.createSObject(new VATCode__c(Entity__c = ent.Id), 'TestFactoryDefaults.VATCodeDefaults',true);
            defaultTvaCode = (VATCode__c)TestFactory.createSObject(new VATCode__c( Name = 'V0 - (EXONERATION DE TVA  0%)',VATCodeNumber__c = 'V0',
                                                                                            VAT__c = 0 ,  Entity__c = ent.Id),
                                                                              'TestFactoryDefaults.VATCodeDefaults',true);
         }
    } 
    
    
    @IsTest
    public static void  getListByIdTest() {
        //set up test data
        System.runAs(testUser) { 
	    	Test.startTest();
            	List<VATCode__c> tvaList = EM023_TVACode.getListById(new Set<ID>{tva.Id});
            Test.stopTest();
            //expecting list of one contractLine 
            System.assertEquals(tvaList.size(), 1); 
         }
    }
      @IsTest    
      public static void getDefaultVATCodeTest(){
          List<String> entitiesCountry= new List<String>{ent.Pays__c};
          Set<Id> entities = new Set<Id>{ent.Id};
          System.runAs(testUser) { 
	      Test.startTest();
          List<VATCode__c> defaultTvaRecord = EM023_TVACode.getDefaultVATCode(entitiesCountry , entities);
          Test.stopTest();
          System.assertEquals(defaultTvaRecord.size()>0, true); 
         }
    }
}