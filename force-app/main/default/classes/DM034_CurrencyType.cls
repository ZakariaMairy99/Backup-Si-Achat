/**
* @File Name        :  DM034_CurrencyType
* @Description      :  Data Manager 034 : Gestion des requêtes sur les type des devises.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class DM034_CurrencyType {
    
    private static String CLASS_NAME = 'DM034_CurrencyType';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('CurrencyType');

    /**
    * @Description      :   This method returns list of active currencies.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   List<CurrencyType> list of active currencies
    * @Modification Log :
   
    * -------------------------------------------------------------------------------------
    **/
    public static List<CurrencyType> getListActiveCurrencies() {
        PAD.debugLogBegin(CLASS_NAME, 'getListActiveCurrencies', '');

        List<CurrencyType> currencies = new List<CurrencyType>();

        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM CurrencyType where IsActive=true';
        currencies = new List<CurrencyType>((List<CurrencyType>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getListActiveCurrencies', '[RESULTS] :' + currencies);
        return currencies;
    }

}