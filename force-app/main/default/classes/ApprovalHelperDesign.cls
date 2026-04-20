public with sharing class ApprovalHelperDesign {
    
    // Translate English step status to French
    private static String translateStatus(String englishStatus) {
        Map<String, String> statusMap = new Map<String, String>{
            'Approved' => 'Approuvé',
            'Rejected' => 'Rejeté',
            'Pending' => 'En attente',
            'Started' => 'Démarré',
            'NoResponse' => 'Aucune réponse'
        };
        return statusMap.containsKey(englishStatus) ? statusMap.get(englishStatus) : englishStatus;
    }
    
    public class PathStep {
        @AuraEnabled public String stepId;
        @AuraEnabled public String stepName;
        @AuraEnabled public String actorName;
        @AuraEnabled public String status; // Approuvé, Rejeté, En attente, Démarré
        @AuraEnabled public DateTime createdDate;
        @AuraEnabled public String comments;
        @AuraEnabled public Boolean isCurrent; // Is this the active step?
        @AuraEnabled public Boolean isCompleted; // Should it be green?
        @AuraEnabled public Boolean isPendingAction; // Should we show buttons?
        @AuraEnabled public String workItemId; 
    }

    @AuraEnabled(cacheable=true)
    public static List<PathStep> getApprovalData(Id recordId) {
        List<PathStep> pathSteps = new List<PathStep>();
        
        // 1. Get the Process Instance
        ProcessInstance pi;
        try {
            pi = [SELECT Id, Status, 
                  (SELECT Id, StepStatus, Actor.Name, Comments, CreatedDate, ProcessNode.Name FROM StepsAndWorkitems ORDER BY CreatedDate ASC),
                  (SELECT Id, ActorId, Actor.Name, ProcessInstanceId FROM Workitems) 
                  FROM ProcessInstance 
                  WHERE TargetObjectId = :recordId 
                  ORDER BY CreatedDate DESC LIMIT 1];
        } catch (Exception e) { return null; } // No approval found

        if (pi == null) return null;

        // Map pending items for quick lookup
        Map<Id, ProcessInstanceWorkitem> pendingMap = new Map<Id, ProcessInstanceWorkitem>();
        for (ProcessInstanceWorkitem pwi : pi.Workitems) {
            pendingMap.put(pwi.ActorId, pwi);
        }

        // 2. Build the Path from History
        for (ProcessInstanceHistory step : pi.StepsAndWorkitems) {
            // Skip "Aucune réponse" or weird internal system steps if necessary
            if (step.StepStatus == 'NoResponse') continue;

            PathStep wrapper = new PathStep();
            wrapper.stepId = step.Id;
            wrapper.createdDate = step.CreatedDate;
            wrapper.actorName = step.Actor.Name;
            wrapper.comments = step.Comments;
            
            // Naming Logic
            if (step.StepStatus == 'Started') wrapper.stepName = 'Soumis';
            else if (step.ProcessNode != null) wrapper.stepName = step.ProcessNode.Name;
            else wrapper.stepName = translateStatus(step.StepStatus);

            wrapper.status = translateStatus(step.StepStatus);

            // State Logic
            if (step.StepStatus == 'Approved' || step.StepStatus == 'Started') {
                wrapper.isCompleted = true;
                wrapper.isCurrent = false;
            } else if (step.StepStatus == 'Rejected') {
                wrapper.isCompleted = false; // Will handle as error in JS
                wrapper.isCurrent = true; // Stop here
            } else if (step.StepStatus == 'Pending') {
                wrapper.isCompleted = false;
                wrapper.isCurrent = true;
                // Check if current user is the approver
                if (pendingMap.containsKey(UserInfo.getUserId())) {
                    wrapper.isPendingAction = true;
                    wrapper.workItemId = pendingMap.get(UserInfo.getUserId()).Id;
                }
            }
            
            pathSteps.add(wrapper);
        }
        
        return pathSteps;
    }

    @AuraEnabled
    public static void processApproval(String workItemId, String action, String comments) {
        Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
        req.setComments(comments);
        req.setAction(action);
        req.setWorkitemId(workItemId);
        Approval.process(req);
    }
}