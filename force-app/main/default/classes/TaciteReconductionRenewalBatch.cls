/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Used to create a new version of 'Contrat a tacite de reconduction' if exprirationDate==today
 */
global  with sharing class TaciteReconductionRenewalBatch implements Database.Batchable<sObject>, Database.Stateful{
    
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(EM008_Contract.getTaciteReconductionRenewalBatchQuery());
    }

    global void execute(Database.BatchableContext bc, List<Contract__c> scope){
        Set<Id> recordIds = new Set<Id>();
        if(scope!= null){
            recordIds = EM008_Contract.getRecordsIds(scope);
            List<Contract__c> contracts = SM003_AddContractNewVersion.cloneContracts(recordIds,'TaciteReconductionRenewalBatch' , false);
        }
    }    
    global void finish(Database.BatchableContext bc){
        System.debug(' Contrats à tacite de reconduction ont été créé ! ');
    }    

}