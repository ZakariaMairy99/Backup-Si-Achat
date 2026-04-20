/**
* @File Name        :  EM032_OrganizationEmailSettingsMdt
* @Description      :  Entity Manager 032 : Gestion de la custom metaData type OrganizationEmailSettings.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Entity Manager
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public class EM032_OrganizationEmailSettingsMdt {
    
	private static String CLASS_NAME = 'EM032_OrganizationEmailSettingsMdt';
    
    public static List<OrganizationEmailSettings__mdt> getAll(){
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');
        
        List<OrganizationEmailSettings__mdt> organizationEmailSetting = DM032_OrganizationEmailSettingsMdt.getAll();
            
        return organizationEmailSetting;
    }
    
    public static List<OrganizationEmailSettings__mdt> getListByCountry(Set<String> countries){
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');
        
        List<OrganizationEmailSettings__mdt> organizationEmailSetting = DM032_OrganizationEmailSettingsMdt.getListByCountry(countries);
            
        return organizationEmailSetting;
    }
    
    
    public static Map<String, String> getMapCountryEmail(){
        PAD.debugLogBegin(CLASS_NAME, 'getMapCountryEmail', '');
        
        Map<String, String> mapCountryWideEmail = new Map<String, String>();
                
        for(OrganizationEmailSettings__mdt setting : DM032_OrganizationEmailSettingsMdt.getAll()){
            mapCountryWideEmail.put(setting.Country__c, setting.EmailName__c);
        }
        
        PAD.debugLogBegin(CLASS_NAME, 'getMapCountryEmail', '[RESULT] : ' + mapCountryWideEmail);
        return mapCountryWideEmail;
    }
    
}