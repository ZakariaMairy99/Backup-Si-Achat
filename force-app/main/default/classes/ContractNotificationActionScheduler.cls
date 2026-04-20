/**
 * @description       : 
 * @author            : D&A TECHNOLOGIES
 * @group             : 
 * @last modified on  : 
 * @last modified by  : D&A TECHNOLOGIES
 * Modifications Log 
 * Ver   Date         Author           Modification

**/
global class ContractNotificationActionScheduler implements Schedulable{
    global void execute(SchedulableContext sc) {
        Database.executebatch(new APB005_ContractNotificationAction(),10000);
    }
}