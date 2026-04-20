/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description used in ManageApprovalProcessSchedule "Scheduled Class" 
 */
global class ManageApprovalProcessBatch implements Database.Batchable<sObject> {

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(EM013_Absence.getQueryBatchAbsences());
    }

    global void execute(Database.BatchableContext bc, List<Absence__c> absenceList) {
        SM006_ManageApprovalProcess.mainMethode(absenceList);
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('ManageApprovalProcessBatch finished !');
    }
}