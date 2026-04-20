/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
global class ManageApprovalProcessSchedule implements Schedulable {

    global void execute(SchedulableContext sc) { 
        Database.executebatch(new ManageApprovalProcessBatch(),200);
    }
}