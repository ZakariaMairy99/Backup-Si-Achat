/**
* @File Name        :  DM032_OrganizationEmailSettingsMdtTest
* @Description      :  Data Manager 032 : Gestion de la custom metaData type OrganizationEmailSettings.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Data Manager TEST
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
@isTest
public class DM032_OrganizationEmailSettingsMdtTest {
    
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
        List<OrganizationEmailSettings__mdt> organizationEmailSetting=DM032_OrganizationEmailSettingsMdt.getAll();
        Test.stopTest();
        
        System.assertEquals(organizationEmailSetting.size(), 5);
        }
    }
    
    @IsTest
    public static void getListByCountryTest(){
        System.runAs(testUser) { 
        String  country='France';
        Test.startTest();     
        List<OrganizationEmailSettings__mdt> organizationEmailSetting =DM032_OrganizationEmailSettingsMdt.getListByCountry(new Set<String>{country});
        Test.stopTest();
        System.assertEquals(organizationEmailSetting.size(), 0);
        }
    }
}