/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 026 - Gestion des requêtes sur l'objet EmailTemplate
 */
public with sharing class DM026_EmailTemplate {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<EmailTemplate> getListByDeveloperName( Set<String> templateNames ) {
        return [SELECT Id,DeveloperName FROM EmailTemplate WHERE DeveloperName IN :templateNames];
    }

    //used in testClass
    public static List<EmailTemplate> getRecordsByFilter(String filter) {
        String finalQuery = 'SELECT Id,DeveloperName FROM EmailTemplate ' + filter ;
        System.debug('Final Query::::' + finalQuery);
        List<EmailTemplate> recordList = database.query(finalQuery);
        return recordList;
    }
}