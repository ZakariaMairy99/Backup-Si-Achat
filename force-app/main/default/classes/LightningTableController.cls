public class LightningTableController {
    
    @AuraEnabled
    public static String getFieldSet(String sObjectName, String fieldSetName) {
        String result = '';
        try{
            SObjectType objToken = Schema.getGlobalDescribe().get(sObjectName);
            Schema.DescribeSObjectResult d = objToken.getDescribe();
            Map<String, Schema.FieldSet> FsMap = d.fieldSets.getMap();
            system.debug('>>>>>>> FsMap >>> ' + FsMap);
            if(FsMap.containsKey(fieldSetName))
                for(Schema.FieldSetMember f : FsMap.get(fieldSetName).getFields()) {
                    if(result != ''){
                        result += ',';
                    }
                    String jsonPart = '{';
                    jsonPart += '"label":"' + f.getLabel() + '",';
                    jsonPart += '"required":"' + (f.getDBRequired() || f.getRequired()) + '",';
                    jsonPart += '"type":"' + (f.getType()) + '",';
                    jsonPart += '"name":"' + f.getFieldPath() + '"';
                    jsonPart += '}';
                    result += jsonPart;
                }
        }
        catch(Exception e){
            result += e.getLineNumber() + ' : ' + e.getMessage();
        }
        return '['+result+']';
    }
    
    @AuraEnabled
    public static String getRecords(String sObjectName, String parentFieldName, String parentRecordId, String fieldNameJson){
        System.debug(' get record  sObjectName'+sObjectName+'  parentFieldName '+parentFieldName);
		         System.debug(' get record  parentRecordId'+parentRecordId);

        List<sObject> lstResult = new List<sObject>();
        String result = '[]';
        try{
            List<String> fieldNames = (List<String>) JSON.deserialize(fieldNameJson, List<String>.class);
            System.debug('fieldNames '+fieldNames);
            Set<String> setFieldNames = new Set<String>();
            String query = 'SELECT ' + String.join(fieldNames, ',') + ' FROM ' + sObjectName;
            if(parentFieldName != NULL && parentFieldName != '' && parentRecordId != NULL){
                query += ' WHERE ' + parentFieldName + '= \'' +  parentRecordId + '\'';
            }
            if(parentFieldName.equals('Contract__c') ){
                System.debug(' if contract __c ');
                query+=' order by MilestoneDate__c';
                System.debug('query '+query);

            }
            for(sObject s : Database.query(query)){
                lstResult.add(s);
            }
            if(lstResult.size() > 0) {
                result = JSON.serialize(lstResult);
            }
        }
        catch(Exception e){
            result += e.getLineNumber() + ' : ' + e.getMessage();
        }
        return result;
    }
    
    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 27/06/2020
     * @modified by D&A TECHNOLOGIES 
     * @description Method to get value of TECK LOCK Field
     * @return boolean
     */
    @AuraEnabled
    public static Map<String,String> getIsoCode(String sObjectName, String recordId){
        return DM000_sObjectDescriber.getIsoCode( sObjectName,  recordId);
    }
    
    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 27/06/2020
     * @description Method to get value of TECK LOCK Field
     * modified by D&A TECHNOLOGIES 
     * @return boolean
     */
    @AuraEnabled
    public static Boolean getLockValue(String sObjectName, Id recordId){
        return  DM000_sObjectDescriber.getLockValue(sObjectName, recordId);
    }
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 24/06/2020
     * @date Modification 27/07/2020 by aniss
     * @description Méthode permettant de cloner un enregistrement d'un objet 
     * @param sObjectName String Nom du sObject
     * @param recordId Id l'id de l'enregistrement
     */
    @AuraEnabled
    public static void cloneRecord(String sObjectName, Id recordId){
        
        List<sObject> lstResult = new List<sObject>();
        if (recordId != null && sObjectName != null) {
            try {
                Map <String, Schema.SObjectField> fieldMap = Schema.getGlobalDescribe().get(sObjectName).getDescribe().fields.getMap();
                
                String fields = DM000_sObjectDescriber.constructFieldListForQueryFrom(sObjectName);
                for(sObject s : ObjectUtils.getRecordById(sObjectName,fields,new Set<Id>{recordId})){
                    sObject newsObj = Schema.getGlobalDescribe().get(sObjectName).newSObject();
                    for(String fieldName : fieldMap.keySet()) {
                        System.debug('field Name >> value >> is Accesssible && Createaable?');
                        System.debug('field Name==> '+fieldName);
                        System.debug('value==> '+s.get(fieldName));
                        if(fieldMap.get(fieldName).getDescribe().isAccessible()==true && fieldMap.get(fieldName).getDescribe().isCreateable()==true) {
                            System.debug('is Accesssible && Createaable? ==> true');
                            newsObj.put(fieldName,s.get(fieldName));                            
                        }else{
                            System.debug('is Accesssible && Createaable? ==> false');
                        }
                        //return is Accesssible && Createaable? ==> false
                    }
                    lstResult.add(newsObj);
                }
                System.debug('new records to Insert');
                System.debug(lstResult);
                if(lstResult.size() > 0){
                    ObjectUtils.insertRecord(lstResult);
                }
            } catch (Exception e) {
                //handle error...
                throw new AuraHandledException('Darn it! Something went wrong: '
                                               + e.getLineNumber() + ' : ' + e.getMessage());	
            }
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 24/06/2020
     * @date Modification 27/07/2020
     * @description Méthode permettant de supprimer un enregistrement d'un objet 
     * @param sObjectName String Nom du sObject
     * @param recordId Id l'id de l'enregistrement
     */
    @AuraEnabled
    public static void deleteRecord(String sObjectName, Id recordId){
        
        if (recordId != null && sObjectName != null) {
            try {
                
                ObjectUtils.deleteRecord(sObjectName,new Set<Id>{recordId});
                
            } catch (Exception e) {
                //handle error...
                throw new AuraHandledException('Darn it! Something went wrong: '
                                               + e.getLineNumber() + ' : ' + e.getMessage());	
            }
        }
    }
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 07/08/2020
     * @description Method to get Id of recordType By Name 
     * @param recordTypeName String 
     * @param sObjectName String
     */
    @AuraEnabled
    public static String getRecordTypeIdByName(String recordTypeName ,String sObjectName ){
        String recordTypeID = '';
        
        if (recordTypeName != null && sObjectName != null && recordTypeName != '' && sObjectName != '') {
            try {
                
                recordTypeID = (String) ObjectUtils.recordTypeIdByDevName( sObjectName, recordTypeName );

            } catch (Exception e) {
                return '';	
            }
        }

        return recordTypeID;
    }

}