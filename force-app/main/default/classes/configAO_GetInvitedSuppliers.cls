public class configAO_GetInvitedSuppliers {

    @InvocableMethod(label='3. Lister Fournisseurs Déjà Invités' 
                     description='Récupère la liste des invitations existantes pour cet Appel d\'Offre. Indispensable avant de procéder à une suppression.')
    public static List<InvitedOutput> execute(List<InvitedRequest> requests) {
        List<InvitedOutput> results = new List<InvitedOutput>();
        
        for (InvitedRequest req : requests) {
            InvitedOutput out = new InvitedOutput();
            // Appel à votre méthode existante dans InvitationAOController
            List<Invitation_AO__c> invited = InvitationAOController.getInvitedSuppliers(req.aoId);
            
            out.currentInvitations = new List<InvitedInfo>();
            for (Invitation_AO__c inv : invited) {
                InvitedInfo info = new InvitedInfo();
                info.invitationId = inv.Id; // C'est l'ID de la ligne d'invitation pour la suppression
                info.supplierName = inv.Fournisseur__r.Name;
                info.status = inv.Statut__c;
                out.currentInvitations.add(info);
            }
            results.add(out);
        }
        return results;
    }

    public class InvitedRequest {
        @InvocableVariable(required=true 
                           label='ID Appel d\'Offre' 
                           description='L\'identifiant unique (Record ID) de l\'Appel d\'Offre actuel.')
        public Id aoId;
    }

    public class InvitedOutput {
        @InvocableVariable(label='Liste des Invitations' 
                           description='La liste des enregistrements d\'invitations trouvés avec leurs détails.')
        public List<InvitedInfo> currentInvitations;
    }

    public class InvitedInfo {
        @InvocableVariable(label='ID de l\'Invitation' 
                           description='L\'ID technique de l\'enregistrement d\'invitation (Invitation_AO__c). À utiliser pour l\'action de suppression.')
        public Id invitationId;

        @InvocableVariable(label='Nom du Fournisseur' 
                           description='Le nom de l\'entreprise invitée.')
        public String supplierName;

        @InvocableVariable(label='Statut' 
                           description='Le statut actuel de l\'invitation (ex: En cours de création, Invité).')
        public String status;
    }
}