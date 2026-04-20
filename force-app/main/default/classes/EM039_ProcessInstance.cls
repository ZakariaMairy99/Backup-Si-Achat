/**
 * @author D&A TECHNOLOGIES
 * @date Création
 * @description DM039_ProcessInstance
 */
public with sharing class EM039_ProcessInstance {
    public static List<ProcessInstance> getApprovalStepsByProcessInstanceId(Set<Id> processInstanceIds){
        return  DM039_ProcessInstance.getApprovalStepsByProcessInstanceId(processInstanceIds);
     }
}