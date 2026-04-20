/**
 * @description       : This is the batch responsable of sending email notifications related to the contract object
 * @author            : D&A TECHNOLOGIES
 * @group             : 
 * @last modified on  : 
 * @last modified by  : D&A TECHNOLOGIES
 * Modifications Log 
 * Ver   Date         Author           Modification
 * 1.0    D&A TECHNOLOGIES   Initial Version
**/
global class APB005_ContractNotificationAction implements Database.Batchable<sObject>{
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(EM008_Contract.getNotifactionAction('Contract__c'));
    }

    global void execute(Database.BatchableContext bc, List<Contract__c> contractList) {
        for (Contract__c contract : contractList) {
            System.debug(contract);
        }
        SM021_EmailSentRequest.prepareListForNotifications(contractList);
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('finished!');
    }
}