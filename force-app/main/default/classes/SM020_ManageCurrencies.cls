/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description
* Modification log : KARAM : add Currency Converter from Site : https://lekkimworld.com/2017/06/20/currency-conversion-in-apex/
*/
public with sharing class SM020_ManageCurrencies {
    
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description 
    */
    public static  List<SObject> takeCurrencyFromParentRecord(List<SObject> listObjects,String parentObject,String relationshipApiName) {
        Set<Id> parentRecordsIds = new Set<Id>();
        for(SObject obj : listObjects){
            if(obj.get(relationshipApiName)!=null){
                parentRecordsIds.add( (Id)obj.get(relationshipApiName) );
            }
        }
        if(parentRecordsIds.size() > 0){
            Map<Id,SObject> mapParentRecordById =new Map<Id,SObject>(ObjectUtils.getRecordById(parentObject, 'Id,CurrencyIsoCode', parentRecordsIds));
            if(mapParentRecordById != null && mapParentRecordById.size() > 0) {
                for(SObject obj : listObjects){
                    SObject parentRecord = mapParentRecordById.get((Id)obj.get(relationshipApiName));
                    obj.put('CurrencyIsoCode',parentRecord.get('CurrencyIsoCode'));
                }
            }
        }
        return listObjects;
    }
    
    /* Currency Converter */
    
    private static Map<String, CurrencyType> conversions = null;
    private static String corporateIso = null;
    private static String userIso = null;
    
    /* Initialize corporate currencies setup in Setup. */
    private static void initCorpCurrencies() {
        // build once only
        if (null != conversions) return;
        
        // build map
        conversions = new Map<String, CurrencyType>();
        List<CurrencyType> currencies = EM034_CurrencyType.getListActiveCurrencies();
        for (CurrencyType cur : currencies) {
            conversions.put(cur.IsoCode, cur);
            if (cur.IsCorporate) corporateIso = cur.IsoCode;
        }
    }
    
    /* Read user currency from users preferences. */
    private static void initUserCurrency() {
        // load only once
        if (null != userIso) return;
        
        // get user currency ISO and store it
        List<User> users = EM010_User.getListByIds(new Set<Id>{UserInfo.getUserId()});
        if (users != null || users.size() > 0) {
            userIso = users[0].DefaultCurrencyIsoCode;
        }
    }
    

    public static String getCorporateISO() {
        initCorpCurrencies();
        return corporateIso;
    }

    public static String getUserISO() {
        initUserCurrency();
        return userIso;
    }
    
    /* Convert from supplied currency to corpotate currency. */
    public static Decimal convertToCorporateCurrency(Decimal value, String fromIso) {
        return convert(value, fromIso, getCorporateIso());
    }

    /* Convert from supplied currency to users currency. */
    public static Decimal convertToUserCurrency(Decimal value, String fromIso) {
        return convert(value, fromIso, getUserISO());
    }
    
    /**
     * Convert between two known currencies.
     */
    public static Decimal convert(Decimal value, String fromIso, String toIso) {
        if (String.isEmpty(fromIso) || String.isEmpty(toIso)) {
            return value;
        }
        initCorpCurrencies();
        // ensure valid to/from ISO
        if (!conversions.containsKey(fromIso)) {
           throw new UnknownCurrencyException(Label.ISOCodeNotValid);
        }
        if (!conversions.containsKey(toIso)) {
           throw new UnknownCurrencyException(Label.ISOCodeNotValid);
        }

        // if same currencies we simply round
        if (fromIso.equalsIgnoreCase(toIso)) {
            return value.setScale(conversions.get(fromIso.toUpperCase()).DecimalPlaces, System.RoundingMode.HALF_UP);
        }

        // get values and then rate
        final CurrencyType fromCur = conversions.get(fromIso.toUpperCase());
        final Decimal fromRate = fromCur.ConversionRate;
        final CurrencyType toCur = conversions.get(toIso.toUpperCase());
        final Decimal toRate = toCur.ConversionRate;
        final Decimal rate = toRate/fromRate;

        // calc
        final Decimal result = value * rate;
        final Decimal resultRounded = result.setScale(toCur.DecimalPlaces, System.RoundingMode.HALF_UP);

        // return
        return resultRounded;
    }

    
    public class UnknownUserException extends Exception {
        
    }
    
    public class UnknownCurrencyException extends Exception {
        
    }
    
}