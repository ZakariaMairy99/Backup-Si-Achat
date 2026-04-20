/**
* @File Name        :  EM029_FournisseurCaisseMdt
* @Description      :  Data Manager 029 : Gestion de la custom metaData type FournisseurCaisseSettings.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Entity Manager
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public class DM029_FournisseurCaisseMdt {
    
    private static String CLASS_NAME = 'DM029_FournisseurCaisseMdt';
	private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('FournisseurCaisseSettings__mdt');

    
    public static List<FournisseurCaisseSettings__mdt> getListByEntityCode(Set<String> entityCodes){
        PAD.debugLogBegin(CLASS_NAME, 'getListByEntityCode', '[entityCodes] : ' + entityCodes);
        
        List<FournisseurCaisseSettings__mdt> fournisseurCaisseSettings = new List<FournisseurCaisseSettings__mdt>();
        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM FournisseurCaisseSettings__mdt where DeveloperName IN :entityCodes';
        fournisseurCaisseSettings = new List<FournisseurCaisseSettings__mdt>((List<FournisseurCaisseSettings__mdt>)Database.query(soqlQuery));
                
        PAD.debugLogEnd(CLASS_NAME, 'getListByObjectAndRecordType', '[RESULTS] :' + fournisseurCaisseSettings);
        return fournisseurCaisseSettings;
    }
}