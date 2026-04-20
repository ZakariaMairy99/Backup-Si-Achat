/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Used to create a new version of 'Contrat a tacite de reconduction'
 */
global class TaciteReconductionRenewalScheduler implements Schedulable {

    global void execute(SchedulableContext sc) { 
        Database.executebatch(new TaciteReconductionRenewalBatch(),200);
    }
}