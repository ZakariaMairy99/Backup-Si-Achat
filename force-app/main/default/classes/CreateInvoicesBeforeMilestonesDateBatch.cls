/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Create Invoices two days before MilestonesDate
 * @updated   11/20/2020 => make the batch executes the same day as milestones
 */
global  with sharing class CreateInvoicesBeforeMilestonesDateBatch implements Database.Batchable<sObject>, Database.Stateful{
    
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        System.debug(' query '+EM009_ContractLine.getCreateInvoicesBeforeMilestonesDateBatchQuery());
        return Database.getQueryLocator(EM009_ContractLine.getCreateInvoicesBeforeMilestonesDateBatchQuery());
    }

    global void execute(Database.BatchableContext bc, List<ContractLine__c> scope){
        if(scope!= null){
            System.debug(' scope '+scope);
           SM024_CreateMilestonesInvoices.CreateInvoices(scope);
        }
    }    
    global void finish(Database.BatchableContext bc){
        System.debug(' Factures créés ! ');
    }    

}