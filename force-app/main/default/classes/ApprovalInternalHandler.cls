public with sharing class ApprovalInternalHandler {
    public String message { get; set; }
    public Boolean isError { get; set; }

    public PageReference initAction() {
        String recordId = ApexPages.currentPage().getParameters().get('id');
        String decision = ApexPages.currentPage().getParameters().get('decision');
        isError = false;

        if (String.isBlank(recordId) || String.isBlank(decision)) {
            message = 'Erreur : Paramètres manquants dans l\'URL.';
            isError = true;
            return null;
        }

        try {
            Id workitemId;

            // SI l'ID commence par 04i (Workitem ID fourni par {!ApprovalRequest.ID})
            if (recordId.startsWith('04i')) {
                workitemId = (Id)recordId;
            } 
            // SINON, on cherche le Workitem via l'ID de l'objet (a0q...)
            else {
                List<ProcessInstanceWorkitem> workItems = [
                    SELECT Id 
                    FROM ProcessInstanceWorkitem 
                    WHERE ProcessInstance.TargetObjectId = :recordId 
                    AND ActorId = :UserInfo.getUserId() 
                    LIMIT 1
                ];
                
                if (workItems.isEmpty()) {
                    message = 'Aucune demande d\'approbation active trouvée pour vous. Il est possible que vous ayez déjà traité cette demande.';
                    isError = true;
                    return null;
                }
                workitemId = workItems[0].Id;
            }

            // Exécution de l'action
            Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
            req.setWorkitemId(workitemId);
            req.setAction(decision.equalsIgnoreCase('approve') ? 'Approve' : 'Reject');
            req.setComments('Traité via système d\'approbation rapide.');

            Approval.process(req);

            // Redirection vers l'objet (On récupère l'ID réel de l'objet pour rediriger proprement)
            if (recordId.startsWith('04i')) {
                ProcessInstanceWorkitem wi = [SELECT ProcessInstance.TargetObjectId FROM ProcessInstanceWorkitem WHERE Id = :workitemId LIMIT 1];
                return new PageReference('/' + wi.ProcessInstance.TargetObjectId);
            } else {
                return new PageReference('/' + recordId);
            }

        } catch (Exception e) {
            isError = true;
            message = 'Erreur technique : ' + e.getMessage();
            return null;
        }
    }
}