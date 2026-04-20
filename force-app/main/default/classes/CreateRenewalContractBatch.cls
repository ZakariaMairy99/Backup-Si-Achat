/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification : D&A TECHNOLOGIES
 * @description Used to create a new version of contract that expiration date== 31/12/Current year
 */
global without sharing class CreateRenewalContractBatch implements Database.Batchable<sObject>, Database.Stateful{
    
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = EM008_Contract.getRenewalBatchQuery(EM008_Contract.STATUS_ACTIVE);
        System.debug(' RB query '+query);
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<Contract__c> scope){
        Set<Id> recordIds = new Set<Id>();
        if(scope!= null){
            System.debug(' scope '+scope);

            recordIds = EM008_Contract.getRecordsIds(scope);
            List<Contract__c> contracts = SM003_AddContractNewVersion.cloneContracts(recordIds,'CreateRenewalContractBatch' , false);
        }
    }    
    global void finish(Database.BatchableContext bc){
        System.debug('Contracts were renewed!');
    }    

}