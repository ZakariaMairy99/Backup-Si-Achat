public class configAO_DeleteInvitation {

    @InvocableMethod(label='4. Supprimer une Invitation AO' 
                     description='Supprime un fournisseur de la liste des invités pour un Appel d\'Offre spécifique.')
    public static List<ActionResult> execute(List<DeleteRequest> requests) {
        List<ActionResult> results = new List<ActionResult>();

        for (DeleteRequest req : requests) {
            ActionResult res = new ActionResult();
            try {
                // Appel à votre méthode existante dans le contrôleur LWC
                InvitationAOController.deleteInvitation(req.invitationId);
                
                res.isSuccess = true;
                res.message = 'L\'invitation a été supprimée avec succès.';
            } catch (Exception e) {
                res.isSuccess = false;
                res.message = 'Erreur lors de la suppression : ' + e.getMessage();
            }
            results.add(res);
        }
        return results;
    }

    public class DeleteRequest {
        @InvocableVariable(required=true 
                           label='ID de l\'Invitation' 
                           description='L\'identifiant unique (Record ID) de l\'enregistrement d\'invitation (Invitation_AO__c) à supprimer.')
        public Id invitationId;
    }

    public class ActionResult {
        @InvocableVariable(label='Succès' description='Indique si la suppression a été effectuée en base de données.')
        public Boolean isSuccess;

        @InvocableVariable(label='Message' description='Message de confirmation ou d\'erreur à afficher à l\'utilisateur.')
        public String message;
    }
}