/**
* @File Name        :  DM031_HoldbackMdt
* @Description      :  Data Manager 031 : Gestion des requêtes sur la custom metaData type HoldbackSettings__mdt.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Data Manager
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public class DM031_HoldbackMdt {
    private static String CLASS_NAME = 'DM031_HoldbackMdt';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('HoldbackSettings__mdt');
    
    /**
    * @Description      :   This method returns all data in custom meta data type HoldbackSettings__mdt.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   List<HoldbackSettings__mdt>
    **/
    public static List<HoldbackSettings__mdt> getAll(){
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');
        
        List<HoldbackSettings__mdt> holdbackSettings = new List<HoldbackSettings__mdt>();
        
        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM HoldbackSettings__mdt';
        holdbackSettings = new List<HoldbackSettings__mdt>((List<HoldbackSettings__mdt>)Database.query(soqlQuery));
        
        PAD.debugLogEnd(CLASS_NAME, 'getAll', '[RESULTS] :' + holdbackSettings);
        return holdbackSettings;
    }

}