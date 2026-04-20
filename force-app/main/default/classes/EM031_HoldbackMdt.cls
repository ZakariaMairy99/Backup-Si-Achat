/**
* @File Name        :  EM031_HoldbackMdt
* @Description      :  Entity Manager 031 : Gestion de la custom metaData type HoldbackSettings__mdt.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Entity Manager
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public class EM031_HoldbackMdt {
    private static String CLASS_NAME = 'EM031_HoldbackMdt';
    
    /**
    * @Description      :   This method returns all data in custom meta data type HoldbackSettings__mdt.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   List<HoldbackSettings__mdt>
    **/
    public static Map<String, Decimal> getMapCountryHoldbackPercentage(){
        PAD.debugLogBegin(CLASS_NAME, 'getMapCountryHoldbackPercentage', '');
        
        Map<String, Decimal> mapCountryHoldBackPercentage = new Map<String, Decimal>();
        List<HoldbackSettings__mdt> holdbackSettings = DM031_HoldbackMdt.getAll();
        for(HoldbackSettings__mdt setting : holdbackSettings){
            mapCountryHoldBackPercentage.put(setting.Country__c, setting.Holdback__c);
        }

        PAD.debugLogEnd(CLASS_NAME, 'getMapCountryHoldbackPercentage', '[RESULTS] :' + mapCountryHoldBackPercentage);
        return mapCountryHoldBackPercentage;
    }

}