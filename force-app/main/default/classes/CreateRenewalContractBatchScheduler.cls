/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Used to schedule "CreateRenewalContractBatch" class 
 */
global class CreateRenewalContractBatchScheduler implements Schedulable {

    global void execute(SchedulableContext sc) { 
        Database.executebatch(new CreateRenewalContractBatch(),200);
    }
}