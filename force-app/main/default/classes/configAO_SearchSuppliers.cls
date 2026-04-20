public class configAO_SearchSuppliers {

    @InvocableMethod(label='1. Rechercher Fournisseurs pour AO' 
                     description='Recherche les fournisseurs validés. Filtre automatiquement par la catégorie de l\'Appel d\'Offre si elle n\'est pas fournie.')
    public static List<SearchOutput> execute(List<SearchRequest> requests) {
        List<SearchOutput> results = new List<SearchOutput>();
        
        for (SearchRequest req : requests) {
            SearchOutput out = new SearchOutput();
            
            try {
                // 1. Récupérer la catégorie de l'Appel d'Offre (Automatisation)
                Appel_Offres__c ao = [SELECT Category__c FROM Appel_Offres__c WHERE Id = :req.recordId LIMIT 1];
                
                // 2. Déterminer la catégorie à utiliser (Priorité à l'input de l'agent, sinon celle de l'AO)
                String finalCategory = String.isNotBlank(req.category) ? req.category : ao.Category__c;

                // 3. Fallback : Si aucune catégorie n'est trouvée (ni dans l'AO, ni dans l'input)
                if (String.isBlank(finalCategory)) {
                    out.supplierList = '⚠️ Impossible de rechercher : L\'Appel d\'Offre n\'a pas de catégorie définie. Veuillez me préciser quelle catégorie de fournisseurs vous recherchez (ex: Informatique, Travaux...).';
                    results.add(out);
                    continue;
                }

                // 4. Appel à votre contrôleur LWC existant (Votre logique conservée)
                List<Account> accs = InvitationAOController.getSuppliers(req.searchKey, finalCategory, null);
                
                List<Invitation_AO__c> invited = [SELECT Fournisseur__c FROM Invitation_AO__c WHERE Appel_d_offres__c = :req.recordId];
                Set<Id> invitedIds = new Set<Id>();
                for(Invitation_AO__c i : invited) invitedIds.add(i.Fournisseur__c);

                List<String> supplierLines = new List<String>();
                for (Account a : accs) {
                    String status = invitedIds.contains(a.Id) ? ' [DÉJÀ INVITÉ]' : '';
                    String emailMissing = String.isBlank(a.EmailPrincipale__c) ? ' ⚠️ EMAIL MANQUANT' : '';
                    supplierLines.add('- ' + a.Name + ' (' + a.Categorie_fournisseur__c + ')' + status + emailMissing);
                }
                
                out.supplierList = supplierLines.isEmpty() ? 'Aucun fournisseur trouvé pour la catégorie ' + finalCategory : String.join(supplierLines, '\n');

            } catch (Exception e) {
                out.supplierList = 'Erreur technique lors de la recherche : ' + e.getMessage();
            }
            
            results.add(out);
        }
        return results;
    }

    public class SearchRequest {
        @InvocableVariable(required=true 
                           label='ID Appel d\'Offre' 
                           description='L\'identifiant unique (Record ID) de l\'Appel d\'Offre pour lequel on cherche des fournisseurs.')
        public Id recordId;

        @InvocableVariable(label='Clé de Recherche' 
                           description='Optionnel. Un nom ou une partie du nom pour filtrer les fournisseurs.')
        public String searchKey;

        @InvocableVariable(label='Catégorie Fournisseur' 
                           description='Optionnel. La catégorie métier. Si vide, l\'action utilisera la catégorie définie sur l\'Appel d\'Offre.')
        public String category;
    }

    public class SearchOutput {
        @InvocableVariable(label='Liste des Fournisseurs' 
                           description='Texte formaté contenant la liste des fournisseurs valides, leurs catégories et statuts d\'invitation.')
        public String supplierList;
    }
}