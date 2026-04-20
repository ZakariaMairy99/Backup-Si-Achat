/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description DM039_ProcessInstance
 */
public with sharing class DM039_ProcessInstance {

    public static List<ProcessInstance> getApprovalStepsByProcessInstanceId(Set<Id> processInstanceIds){
       return  [SELECT TargetObjectId,
                                    (SELECT Id, StepStatus, Comments 
                                    FROM Steps
                                    ORDER BY CreatedDate DESC
                                    LIMIT 1 )
                FROM ProcessInstance
                WHERE Id IN :processInstanceIds
                ORDER BY CreatedDate DESC];
    }
}