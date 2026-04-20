/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 025 - Gestion des requêtes sur le customMetaData EmailNotificationMatrix__mdt
 */
public with sharing class DM025_EmailNotificationMatrixMdt {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<EmailNotificationMatrix__mdt> getListUsingFilters( Set<String> objectNames,Set<String> notifTypes,Set<String> countryCodes ) {
        return [SELECT Id,CcAddresses__c,BccAddresses__c,RecipientEmailsApiNameFromObj__c,RecipientEmails__c,
                       RecipientUsersApiName__c,TemplateName__c,Object__c,NotificationType__c,	Country__c
                FROM EmailNotificationMatrix__mdt
                WHERE IsActive__c = true AND Object__c IN :objectNames AND 
                      NotificationType__c IN :notifTypes AND Country__c IN :countryCodes ];
    }

    //used in testClass
    public static List<EmailNotificationMatrix__mdt> getRecordsByFilter(String filter) {
        String finalQuery = 'SELECT Id,Object__c,NotificationType__c,Country__c FROM EmailNotificationMatrix__mdt ' + filter ;
        System.debug('Final Query::::' + finalQuery);
        List<EmailNotificationMatrix__mdt> recordList = database.query(finalQuery);
        return recordList;
    }
}