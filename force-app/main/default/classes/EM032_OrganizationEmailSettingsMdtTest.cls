/**
* @File Name        :  DM032_OrganizationEmailSettingsMdtTest
* @Description      :  Enti Manager 032 : Gestion de la custom metaData type OrganizationEmailSettings.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Data Manager TEST
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
@isTest
public class EM032_OrganizationEmailSettingsMdtTest {
    
    static User testUser;
    static{
        System.debug('>>>START STATIC<<<');
        testUser = TestFactoryDefaults.createAdminUser('TestUserNotif', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    } 
    
    @IsTest 
    public static void getAllTest(){
        System.runAs(testUser) { 
        Test.startTest();
        List<OrganizationEmailSettings__mdt> organizationEmailSetting=EM032_OrganizationEmailSettingsMdt.getAll();
        Test.stopTest();
        
        System.assertEquals(organizationEmailSetting.size(), 5);
        }
    }
    
    @IsTest
    public static void getListByCountryTest(){
        System.runAs(testUser) { 
        String  country='France';
        Test.startTest();     
        List<OrganizationEmailSettings__mdt> organizationEmailSetting =EM032_OrganizationEmailSettingsMdt.getListByCountry(new Set<String>{country});
        Test.stopTest();
        System.assertEquals(organizationEmailSetting.size(), 0);
        }
    }
      
    @IsTest
    public static void getMapCountryEmailTest(){
        System.runAs(testUser) { 
        String  country='France';
        Test.startTest();     
        Map<String, String> organizationEmailSetting =EM032_OrganizationEmailSettingsMdt.getMapCountryEmail();
        Test.stopTest();
        System.assertEquals(organizationEmailSetting.size(), 5);
        }
    }
}