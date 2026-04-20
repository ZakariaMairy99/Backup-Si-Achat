/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
public with sharing class DM006_Reception {
    private static String CLASS_NAME = 'DM006_Reception';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Reception__c');


    
    public static List<Reception__c> getListByIds(Set<Id> Ids) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[Ids] :' + Ids);
        
        List<Reception__c> recList = new List<Reception__c>();
        
        if (Ids != null && Ids.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ',RecordType.DeveloperName FROM Reception__c WHERE Id IN :Ids';
            recList = new List<Reception__c>((List<Reception__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + recList);
        return recList;
    }
    
    public static List<Reception__c> getListByPoIds(Set<Id> poIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListByPoIds', '[poIds] :' + poIds);

        List<Reception__c> recList = new List<Reception__c>();
        if (poIds != null && poIds.size() > 0) {
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM Reception__c WHERE PurchaseOrder__c IN :poIds';
            recList = new List<Reception__c>((List<Reception__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByPoIds', '[RESULTS] :' + recList);
        return recList;
    }


    public static List<Reception__c> getListByOfIds(Set<Id> ofIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListByOfIds', '[ofIds] :' + ofIds);
        
        List<Reception__c> recList = new List<Reception__c>();
        if (ofIds != null && ofIds.size() > 0) {
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM Reception__c WHERE OrderForm__c IN :ofIds';
            recList = new List<Reception__c>((List<Reception__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByOfIds', '[RESULTS] :' + recList);
        return recList;
    }
    
    public static List<Reception__c> getListByOfIdsByFilter(Set<Id> ofIds, String filter){
        PAD.debugLogBegin(CLASS_NAME, 'getListByOfIdsByFilter', '[ofIds] :' + ofIds + ' [filter] :' + filter);
        
        List<Reception__c> recList = new List<Reception__c>();
        if (ofIds != null && ofIds.size() > 0) {
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM Reception__c WHERE OrderForm__c IN :ofIds';
            if(String.isNotBlank(filter) && String.isNotEmpty(filter) ){
                soqlQuery += ' AND ' + filter;
            }
            recList = new List<Reception__c>((List<Reception__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByOfIdsByFilter', '[RESULTS] :' + recList);
        return recList;
    }
    /* @author D&A TECHNOLOGIES 
     * @Method retourn un text  expired en cas de retard de reception 
     * 
     * 
     * */
     public static String getNotifactionAction(String sObjectApiName){
        return 'SELECT Id,Country__c,TECH_ExpiredReception__c FROM '+sObjectApiName+' WHERE TECH_ExpiredReception__c != null';
    }
        /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification 
    * @description get total amount of ttc 
    */
    public static Decimal getTotalAmountTTC(Id recordId){
        Decimal totalTTC=0;
        Reception__c recep= [SELECT AmountTTCReceived__c FROM  Reception__c where Id =:recordId ];
       // if(recep != null){
       // }
         return recep.AmountTTCReceived__c ;

    }

    //used in testClass
    public static List<Reception__c> getRecordsByFilter(String fields , String filter) {
        String finalQuery = 'SELECT '+fields+' FROM Reception__c ' + filter ;
        System.debug('Final Query::::' + finalQuery);
        List<Reception__c> recordList = database.query(finalQuery);
        return recordList;
    }
}