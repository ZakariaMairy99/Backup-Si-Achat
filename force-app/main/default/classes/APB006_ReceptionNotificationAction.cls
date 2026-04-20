/**
 * @description       : This is the batch responsable of sending email notifications related to the RECEPTION object
 * @author            : D&A TECHNOLOGIES
 * @group             : 
 * @last modified on  : 
 * @last modified by  : D&A TECHNOLOGIES
 * Modifications Log 
 * Ver   Date         Author           Modification
 * 1.0     D&A TECHNOLOGIES   Initial Version
**/

global class APB006_ReceptionNotificationAction implements Database.Batchable<sObject>{
    global Database.QueryLocator start(Database.BatchableContext rc) {
        return Database.getQueryLocator(EM006_Reception.getNotifactionAction('Reception__c'));
    }

    global void execute(Database.BatchableContext rc, List<Reception__c> receptionList) {
        SM021_EmailSentRequest.prepareListForNotifications(receptionList);
    }

    global void finish(Database.BatchableContext rc) {
        System.debug('finished!');
    }
}