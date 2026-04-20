public with sharing class AppelOffreApprovalService {

    public static AppelOffreRouterResult runApproval(String recordId, String comment, String action) {
        AppelOffreRouterResult res = new AppelOffreRouterResult();
        res.recordId = recordId;

        try {
            if (String.isBlank(recordId)) {
                throw new AppelOffreException('Le record cible est obligatoire.');
            }

            Id targetId = (Id) recordId;

            switch on action {
                when 'INIT_STEPS' {
                    ApprovalProcessService.setDefaultApprovalProcessSteps(targetId);
                    res.success = true;
                    res.message = 'Étapes d\'approbation initialisées.';
                }
                when 'SUBMIT' {
                    ApprovalProcessActionsController.submitProcessAction(targetId, comment);
                    res.success = true;
                    res.message = 'Record soumis pour approbation.';
                }
                when 'APPROVE' {
                    ApprovalProcessActionsController.approvProcessAction(targetId, comment, true);
                    res.success = true;
                    res.message = 'Approbation effectuée.';
                }
                when 'REJECT' {
                    ApprovalProcessActionsController.approvProcessAction(targetId, comment, false);
                    res.success = true;
                    res.message = 'Rejet effectué.';
                }
                when 'VALIDATE_CURRENT_APPROVER' {
                    String validation = ApprovalProcessActionsController.validateApprovalAction(targetId);
                    res.success = String.isBlank(validation);
                    res.validationMessage = validation;
                    res.message = String.isBlank(validation) ? 'Utilisateur valide pour cette étape.' : validation;
                }
                when else {
                    throw new AppelOffreException('Action Approbation inconnue: ' + action);
                }
            }
        } catch (Exception e) {
            res.success = false;
            res.message = 'ERREUR: ' + e.getMessage();
        }

        return res;
    }

    public class AppelOffreException extends Exception {}
}