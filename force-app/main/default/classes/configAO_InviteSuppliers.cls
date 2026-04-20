public class configAO_InviteSuppliers {

    @InvocableMethod(label='2. Inviter Fournisseurs à l\'AO' 
                     description='Enregistre officiellement les invitations pour les fournisseurs sélectionnés dans l\'Appel d\'Offre.')
    public static List<ActionResult> execute(List<InviteRequest> requests) {
        List<ActionResult> results = new List<ActionResult>();
        for (InviteRequest req : requests) {
            ActionResult res = new ActionResult();
            
            // Validation Email
            List<Account> checkEmails = [SELECT Name FROM Account WHERE Id IN :req.supplierIds AND EmailPrincipale__c = null];
            if (!checkEmails.isEmpty()) {
                res.isSuccess = false;
                res.message = 'Erreur : ' + checkEmails[0].Name + ' n\'a pas d\'email renseigné.';
                results.add(res);
                continue;
            }

            try {
                // Appel à votre méthode LWC existante
                InvitationAOController.saveInvitations(req.recordId, req.supplierIds);
                res.isSuccess = true;
                res.message = 'Succès : ' + req.supplierIds.size() + ' fournisseur(s) invité(s).';
            } catch (Exception e) {
                res.isSuccess = false;
                res.message = 'Erreur technique : ' + e.getMessage();
            }
            results.add(res);
        }
        return results;
    }

    public class InviteRequest {
        @InvocableVariable(required=true label='ID Appel d\'Offre' description='L\'identifiant unique (Record ID) de l\'Appel d\'Offre.')
        public Id recordId;

        @InvocableVariable(required=true label='Liste IDs Fournisseurs' description='La collection d\'identifiants (IDs Account) des fournisseurs à inviter.')
        public List<Id> supplierIds;
    }

    public class ActionResult {
        @InvocableVariable(label='Succès' description='Indique si l\'opération a réussi.')
        public Boolean isSuccess;

        @InvocableVariable(label='Message' description='Message de confirmation ou d\'erreur.')
        public String message;
    }
}