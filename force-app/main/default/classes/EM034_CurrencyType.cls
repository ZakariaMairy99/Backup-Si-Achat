/**
* @File Name        :  EM034_CurrencyType
* @Description      :  Entity Manager 034 : Gestion de CurrencyType.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public with sharing class EM034_CurrencyType {
     
    private final static String CLASS_NAME = 'EM034_CurrencyType';

    /**
    * @Description      :   This method returns list of active currencies.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   List<CurrencyType> list of active currencies
    * @Modification Log :
    * 1.0       			 					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static List<CurrencyType> getListActiveCurrencies() {
        PAD.debugLogBegin(CLASS_NAME, 'getListActiveCurrencies', '');

        List<CurrencyType> currencies = DM034_CurrencyType.getListActiveCurrencies();

        PAD.debugLogEnd(CLASS_NAME, 'getListActiveCurrencies', '[RESULTS] :' + currencies);
        return currencies;
    }

}