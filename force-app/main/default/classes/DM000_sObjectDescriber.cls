/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Datas Manager 000 - Gestion des requêtes sur tous les objets (sObjects)
*/
global class DM000_sObjectDescriber {
    
    
    global static final Map <String, Schema.SObjectType> schemaMap;
    
    
    global class Pair {
        public String key {get; set;}
        public String val {get; set;}
    }
    
    static {
        schemaMap = Schema.getGlobalDescribe();
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Méthode permettant de retourner une liste de champs pour un objet donné
* @param sObjectName String Nom du sObject
* @return List<String> liste des champs du sObject en paramètre
*/
    global static List<String> getFieldsListFor(String sObjectName) {
        system.debug('## sObject : ' + sObjectName);
        Map <String, Schema.SObjectField> fieldMap = schemaMap.get(sObjectName).getDescribe().fields.getMap();
        List<String> fieldsList = new List<String>();
        for (Schema.SObjectField sfield : fieldMap.Values()) {
            schema.describefieldresult dfield = sfield.getDescribe();
            Pair field = new Pair();
            field.key = dfield.getname();
            fieldsList .add(field.key);
        }
        return fieldsList;
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création
* @date Modification 
* @description Méthode permettant de retourner une liste de champs pour un objet donné
* @param sObjectName String Nom du sObject
* @return String liste des champs du sObject en paramètre
*/
    global static String constructFieldListForQueryFrom(String sObjectName) {
        return constructFilteredFieldListForQueryFrom(sObjectName, '');
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Returns all fields EXCEPT those ending with the specified string 
* @param sObjectName String Nom du sObject
* @param notEndingFilter String specifies the endding name of the fields to omit
* @return String liste des champs du sObject en paramètre
*/
    global static String constructFilteredFieldListForQueryFrom(String sObjectName, String notEndingFilter) {
        List<String> fieldsList = getFieldsListFor(sObjectName);
        String fieldsQuery = '';
        system.debug('## fieldsList : ' + fieldsList);
        for (String field : fieldsList) {
            if (String.isEmpty(notEndingFilter) || !field.endsWith(notEndingFilter)) {
                fieldsQuery = fieldsQuery + '' + field + ',';
            }
        }
        
        return fieldsQuery.replace(fieldsQuery, fieldsQuery.substring(0, fieldsQuery.length() - 1));
    }
    
    
    /**
*  @author D&A TECHNOLOGIES
* @date Création 
* @description Method to get value of TECK LOCK Field
* modified by D&A TECHNOLOGIES
* @return boolean
*/
    
    public static Boolean getLockValue(String sObjectName, Id recordId){
        String soqlQuery = 'SELECT TECH_Locked__c FROM ' + sObjectName + ' WHERE Id =:recordId';
        sObject po = Database.query(soqlQuery);
        return (Boolean)po.get('TECH_Locked__c');  }
    
    
    
    /**
*  @author D&A TECHNOLOGIES
* @date Création 27/06/2020
* @description Method to get value of TECK LOCK Field
* @return boolean
*/
    
    public static Map<String,String> getIsoCode(String sObjectName, String recordId){
        Map<String,String> mapIsoCode = new Map<String,String>();
        String soqlQuery = 'SELECT CurrencyIsoCode , toLabel(CurrencyIsoCode) CurrencyLabel FROM ' + sObjectName + ' WHERE Id =:recordId';
        sObject isoCode = Database.query(soqlQuery);
        mapIsoCode.put('CurrencyIsoCode',(String)isoCode.get('CurrencyIsoCode'));
        mapIsoCode.put('CurrencyLabel',(String)isoCode.get('CurrencyLabel'));
        return mapIsoCode;
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static Object getRecordByIdAndObjApiName(Id recordId , String objectApiName){
        String soqlQuery = 'SELECT Id,Name FROM '+objectApiName+' WHERE Id = :recordId Limit 1';
        return (Object)Database.query(soqlQuery);
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static List<sObject> lookUpSearch(String searchTerm, String objectName, String filters, String recordId, String fields){
        Integer limitNum = 20;
        
        String finalQuery = 'SELECT ' + fields + ' FROM ' + objectName;
        
        if(String.isBlank(recordId)){
            if(String.isNotBlank(searchTerm)){
                finalQuery += ' WHERE Name Like  \'%' + searchTerm + '%\' ';
            }
            
            if(String.isNotBlank(filters)){
                finalQuery += String.isNotBlank(searchTerm) ? ' AND ' : ' WHERE ';
                finalQuery += filters;
            }
        }else{
            finalQuery += ' WHERE Id =  \'' + recordId + '\'';
        }
        
        finalQuery+= ' LIMIT ' + limitNum;
        
        System.debug('Final Query::::' + finalQuery);
        
        List<sObject> lookUpList = database.query(finalQuery);
        
        return lookUpList;
    }
    
    
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static List<sObject> getRecordById(String sObjectName,String fields,Set<Id> recordIds){
        
        String finalQuery = 'SELECT ' + fields + ' FROM ' + sObjectName + ' WHERE Id IN :recordIds';
        
        System.debug('Final Query::::' + finalQuery);
        
        List<sObject> recordList = database.query(finalQuery);
        
        return recordList;
    }
    
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static void deleteRecord(String sObjectName, Set<Id> recordIds){
        String soqlQuery = 'SELECT Id FROM ' + sObjectName + ' WHERE Id IN :recordIds';
        List<sObject> listRecords = Database.query(soqlQuery);
        delete listRecords;
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static void insertRecord(List<sObject> lstToInsert){
        insert lstToInsert;
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static List<sObject> getApprovalProcessStepsByStatus(String sObjectName, String status){
        String soqlQuery = 'SELECT TECH_ApprovalProcessSteps__c FROM ' + sObjectName +
            ' WHERE Status__c = \''+ status +'\'';
        return database.query(soqlQuery);
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static List<sObject> getRecordsByFiltredFieldId(String sObj,String fields, String fieldApi,Set<Id> recordIds){
        return (List<sObject>) database.query('SELECT ' + fields + ' FROM ' + sObj + 
                                              ' WHERE ' + fieldApi + ' IN :recordIds');
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description
*/
    public static SObject getobjectRolledBacked(Id recordId) {
        Id sampleid = recordId;
        String roll = String.valueOf(sampleid.getsobjecttype());
        String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom(roll);
        String soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM ' + roll + ' WHERE Id =:recordId LIMIT 1';
        SObject obj =  Database.query(soqlQuery);
        return obj;
    }
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description get object having  pending status 
*/
    public static List<sObject> getPendingApprovalObjectRecords(String sObjectName ,String status ){
        String soqlQuery = 'SELECT Id , Name , TECH_ApprovalsID__c  FROM ' + sObjectName +
            ' WHERE Status__c = \''+ status +'\'';
        return database.query(soqlQuery);
    }
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description get Recoreds  by object and status  
*/
    @AuraEnabled
    public static List<sObject> getPendingApprovalObjectRecordsByCurrentUserId( String sObjectName ,String status ){
        Id loggedInUserId = UserInfo.getUserId();
        String soqlQuery = 'SELECT Id , Name , RecordType.Name  , TECH_ApprovalsID__c  , Status__c, CreatedDate  FROM ' + sObjectName +
            ' WHERE Status__c = \''+ status +'\' AND TECH_ApprovalsID__c LIKE \'%'+ loggedInUserId +'%\'order by Name';
        return database.query(soqlQuery);
    }
    
}