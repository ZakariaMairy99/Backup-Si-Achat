/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Create Invoices two days before MilestonesDate
 */
global class  CreateInvoicesBeforeMDBatchScheduler implements Schedulable {

    global void execute(SchedulableContext sc) { 
        Database.executebatch(new CreateInvoicesBeforeMilestonesDateBatch(),200);
    }
}