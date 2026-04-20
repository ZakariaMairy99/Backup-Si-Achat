/**
* @File Name        :  DM018_Entity
* @Description      :  Data Manager 017 : Gestion des requêtes sur l'objet Entity__c.
* @Author           :  teamTest
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class DM018_Entity {
    
    private static String CLASS_NAME = 'DM018_Entity';

    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Entity__c');
     
    public static List<Entity__c> getListByPays(set<String> pays) {
        if((pays != null && pays.size() > 0)){
            return [SELECT Id,Name,Pays__c  FROM Entity__c WHERE Pays__c IN :pays];
        }
        return null;
    }
    
    public static List<Entity__c> getListByIds(Set<Id> entityIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[entityIds] :' + entityIds);

        List<Entity__c> entityList = new List<Entity__c>();

        if (entityIds != null && entityIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM Entity__c WHERE Id IN :entityIds';
            entityList = new List<Entity__c>((List<Entity__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + entityList);
        return entityList;
    }
    /**
     * @author 
     * @date Création 
     * @date Modification
     * @description get listbyId using custom fields
     */
    public static List<Entity__c> getListByIds(Set<Id> entityIds , String fieldTochange){

        List<Entity__c> entityList = new List<Entity__c>();

        if (entityIds != null && entityIds.size() > 0) {
            // on veut le label du pays et non pas API Name
            String fields = ObjectUtils.ReplaceFieldInAllFieldStringWithFunction(ALL_FIELDS, fieldToChange, 'ToLabel');
            String soqlQuery = 'SELECT ' + fields + ' FROM Entity__c WHERE Id IN :entityIds';
            entityList = new List<Entity__c>((List<Entity__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + entityList);
        return entityList;
    }
}