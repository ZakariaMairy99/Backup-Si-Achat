/**
* @File Name        :  EM029_FournisseurCaisseMdt
* @Description      :  Entity Manager 029 : Gestion de la custom metaData type FournisseurCaisseSettings.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Entity Manager
* @Modification Log :
* 1.0       								D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public class EM029_FournisseurCaisseMdt {
    
    private static String CLASS_NAME = 'EM029_FournisseurCaisseMdt';
    
    public static List<FournisseurCaisseSettings__mdt> getListByEntityCode(Set<String> entityCodes){
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '[entityCodes] : ' + entityCodes);
        
        List<FournisseurCaisseSettings__mdt> fournisseurCaisseSettings = DM029_FournisseurCaisseMdt.getListByEntityCode(entityCodes);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByObjectAndRecordType', '[RESULTS] :' + fournisseurCaisseSettings);
        return fournisseurCaisseSettings;
    }
}