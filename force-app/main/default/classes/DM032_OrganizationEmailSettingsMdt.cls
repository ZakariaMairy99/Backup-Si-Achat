/**
* @File Name        :  DM032_OrganizationEmailSettingsMdt
* @Description      :  Data Manager 032 : Gestion de la custom metaData type OrganizationEmailSettings.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Entity Manager
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public class DM032_OrganizationEmailSettingsMdt {
    
	private static String CLASS_NAME = 'DM032_OrganizationEmailSettingsMdt';
	private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('OrganizationEmailSettings__mdt');
    
    public static List<OrganizationEmailSettings__mdt> getAll(){
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');
        
        List<OrganizationEmailSettings__mdt> organizationEmailSetting = new List<OrganizationEmailSettings__mdt>();
        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM OrganizationEmailSettings__mdt';
        organizationEmailSetting = new List<OrganizationEmailSettings__mdt>((List<OrganizationEmailSettings__mdt>)Database.query(soqlQuery));
                
        PAD.debugLogEnd(CLASS_NAME, 'getAll', '[RESULTS] :' + organizationEmailSetting);
        return organizationEmailSetting;
    }
    
    public static List<OrganizationEmailSettings__mdt> getListByCountry(Set<String> countries){
        PAD.debugLogBegin(CLASS_NAME, 'getListByCountry', '[countries] : ' + countries);
        
        List<OrganizationEmailSettings__mdt> organizationEmailSetting = new List<OrganizationEmailSettings__mdt>();
        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM OrganizationEmailSettings__mdt where Country__c IN :countries';
        organizationEmailSetting = new List<OrganizationEmailSettings__mdt>((List<OrganizationEmailSettings__mdt>)Database.query(soqlQuery));
                
        PAD.debugLogEnd(CLASS_NAME, 'getListByCountry', '[RESULTS] :' + organizationEmailSetting);
        return organizationEmailSetting;
    }
}