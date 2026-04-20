/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 024 - Gestion des requêtes sur l'objet OrgWideEmailAddress
 */
public with sharing class DM024_OrgWideEmailAddress {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<OrgWideEmailAddress> getListByDisplayName( Set<String> displayNames ) {
        return [SELECT Id, DisplayName, Address
                FROM OrgWideEmailAddress
                WHERE DisplayName IN :displayNames];
    }

    //used in testClass
    public static List<OrgWideEmailAddress> getRecordsByFilter(String filter) {
        String finalQuery = 'SELECT Id, DisplayName, Address FROM OrgWideEmailAddress ' + filter ;
        System.debug('Final Query::::' + finalQuery);
        List<OrgWideEmailAddress> recordList = database.query(finalQuery);
        return recordList;
    }
}