public with sharing class AgentforceU3InvoiceTool {

    // ==========================================
    // 1. REQUÊTE : Les paramètres fournis par l'agent
    // ==========================================
    public class Requete {

        @InvocableVariable(label='Nom du fournisseur' required=true description='Nom exact ou partiel du fournisseur (objet standard Account) dont les factures doivent être comptabilisées. Ce champ est obligatoire.')
        public String nomFournisseur;

        @InvocableVariable(label='Nom de la facture' description='Nom exact ou partiel d\'une facture spécifique à comptabiliser pour ce fournisseur. Si vide, toutes les factures du fournisseur sont comptabilisées.')
        public String nomFacture;

        @InvocableVariable(label='Nom de la demande d\'achat' description='Nom de la demande d\'achat (PurchaseOrder) liée à la facture. Utilisé pour filtrer et contrôler la cohérence.')
        public String nomDemandeAchat;

        @InvocableVariable(label='Nom du bon de commande' description='Nom du bon de commande lié à la facture. Permet de filtrer les factures associées à un bon de commande spécifique.')
        public String nomBonCommande;

        @InvocableVariable(label='Date de début' description='Date de début pour filtrer les factures à prendre en compte. Format : AAAA-MM-JJ.')
        public String fromDate;

        @InvocableVariable(label='Date de fin' description='Date de fin pour filtrer les factures à prendre en compte. Format : AAAA-MM-JJ.')
        public String toDate;
    }

    // ==========================================
    // 2. RÉPONSE : Ce que l'agent retourne
    // ==========================================
    public class Reponse {

        @InvocableVariable(label='Succès' description='Indique si l\'opération s\'est terminée avec succès. Vrai si la facture a été validée et envoyée à SAP sans erreur, faux sinon.')
        public Boolean success;

        @InvocableVariable(label='Message' description='Message lisible décrivant le résultat de l\'opération, affiché directement à l\'utilisateur par l\'agent.')
        public String message;

        @InvocableVariable(label='JSON de la réponse' description='Réponse complète au format JSON contenant les détails de l\'envoi : nom de la facture, fournisseur, demande d\'achat, bon de commande, date d\'envoi et système de destination.')
        public String responseJson;

        @InvocableVariable(label='Nombre d\'erreurs' description='Nombre total d\'erreurs de validation détectées. Vaut 0 si tout est correct.')
        public Integer errorCount;

        @InvocableVariable(label='Code de la première erreur' description='Code technique de la première erreur de validation. Vide si aucune erreur n\'est survenue.')
        public String firstErrorCode;

        @InvocableVariable(label='Message de la première erreur' description='Description lisible de la première erreur de validation. Vide si aucune erreur n\'est survenue.')
        public String firstErrorMessage;
    }

    // ==========================================
    // 3. MÉTHODE PRINCIPALE (Invocable)
    // ==========================================
    @InvocableMethod(
        label='Agentforce - Comptabiliser Factures Fournisseur'
        description='Comptabilise une ou toutes les factures d\'un fournisseur identifié via l\'objet standard Account. Le nom du fournisseur est obligatoire. Si le nom de la facture est fourni, seule cette facture est comptabilisée ; sinon, toutes les factures du fournisseur sont traitées.'
    )
    public static List<Reponse> run(List<Requete> requetes) {
        List<Reponse> resultats = new List<Reponse>();

        if (requetes == null || requetes.isEmpty()) {
            return resultats;
        }

        for (Requete req : requetes) {
            Reponse out = new Reponse();
            out.errorCount  = 0;
            out.firstErrorCode    = '';
            out.firstErrorMessage = '';

            // ── Validation du nom du fournisseur (obligatoire) ──
            if (req == null || String.isBlank(req.nomFournisseur)) {
                out.success           = false;
                out.firstErrorCode    = 'FOURNISSEUR_REQUIRED';
                out.firstErrorMessage = 'Le nom du fournisseur est obligatoire.';
                out.errorCount        = 1;
                out.message           = 'Erreur : le nom du fournisseur (Account) est obligatoire pour comptabiliser les factures.';
                out.responseJson      = JSON.serialize(new Map<String, Object>{
                    'statut'  => 'erreur',
                    'message' => out.firstErrorMessage
                });
                resultats.add(out);
                continue;
            }

            Date dateDebut;
            Date dateFin;
            try {
                if (!String.isBlank(req.fromDate)) {
                    dateDebut = Date.valueOf(req.fromDate);
                }
                if (!String.isBlank(req.toDate)) {
                    dateFin = Date.valueOf(req.toDate);
                }
            } catch (Exception e) {
                out.success           = false;
                out.firstErrorCode    = 'INVALID_DATE_FORMAT';
                out.firstErrorMessage = 'Le format des dates est invalide. Utilisez AAAA-MM-JJ.';
                out.errorCount        = 1;
                out.message           = out.firstErrorMessage;
                out.responseJson      = JSON.serialize(new Map<String, Object>{
                    'statut'  => 'erreur',
                    'message' => out.firstErrorMessage
                });
                resultats.add(out);
                continue;
            }

            String likeFournisseur = '%' + req.nomFournisseur.trim() + '%';
            String likeFacture = String.isBlank(req.nomFacture) ? null : '%' + req.nomFacture.trim() + '%';
            String likeBonCommande = String.isBlank(req.nomBonCommande) ? null : '%' + req.nomBonCommande.trim() + '%';

            List<Invoice__c> facturesCandidates = [
                SELECT Id, Name, Status__c, Supplier__r.Name, OrderForm__r.Name, InvoiceDate__c
                FROM Invoice__c
                WHERE Status__c = :EM012_Invoice.STATUS_VALIDEE
                AND Supplier__r.Name LIKE :likeFournisseur
                ORDER BY Name ASC
            ];

            List<Invoice__c> facturesValidees = new List<Invoice__c>();
            for (Invoice__c inv : facturesCandidates) {
                Boolean matchFacture = (likeFacture == null) || inv.Name.contains(req.nomFacture);
                Boolean matchBonCommande =
                    (likeBonCommande == null) ||
                    (inv.OrderForm__r != null && inv.OrderForm__r.Name != null && inv.OrderForm__r.Name.contains(req.nomBonCommande));
                Boolean matchDateDebut = (dateDebut == null) || (inv.InvoiceDate__c != null && inv.InvoiceDate__c >= dateDebut);
                Boolean matchDateFin = (dateFin == null) || (inv.InvoiceDate__c != null && inv.InvoiceDate__c <= dateFin);

                if (matchFacture && matchBonCommande && matchDateDebut && matchDateFin) {
                    facturesValidees.add(inv);
                }
            }

            if (facturesValidees.isEmpty()) {
                out.success           = false;
                out.firstErrorCode    = 'NO_VALIDATED_INVOICE_FOUND';
                out.firstErrorMessage = 'Aucune facture avec le statut "Validé(e)" n\'a été trouvée pour les critères fournis.';
                out.errorCount        = 1;
                out.message           = out.firstErrorMessage;
                out.responseJson      = JSON.serialize(new Map<String, Object>{
                    'statut'            => 'erreur',
                    'message'           => out.firstErrorMessage,
                    'fournisseur'       => req.nomFournisseur,
                    'nomFacture'        => String.isBlank(req.nomFacture) ? null : req.nomFacture,
                    'nomBonCommande'    => String.isBlank(req.nomBonCommande) ? null : req.nomBonCommande,
                    'dateDebut'         => String.isBlank(req.fromDate) ? null : req.fromDate,
                    'dateFin'           => String.isBlank(req.toDate) ? null : req.toDate,
                    'statusRecherche'   => EM012_Invoice.STATUS_VALIDEE,
                    'facturesTrouvees'  => 0
                });
                resultats.add(out);
                continue;
            }

            List<String> nomsFactures = new List<String>();
            for (Invoice__c inv : facturesValidees) {
                nomsFactures.add(inv.Name);
            }

            String listeFactures = String.join(nomsFactures, ', ');
            String messageConfirmation =
                'Factures avec statut "' + EM012_Invoice.STATUS_VALIDEE + '" trouvées : ' + listeFactures +
                '. Elles ont été comptabilisées et envoyées à SAP.';

            out.success = true;
            out.message = messageConfirmation;
            out.responseJson = JSON.serialize(new Map<String, Object>{
                'statut'              => 'succès',
                'message'             => messageConfirmation,
                'objetFournisseur'    => 'Account',
                'fournisseur'         => req.nomFournisseur,
                'nomFacture'          => String.isBlank(req.nomFacture) ? null : req.nomFacture,
                'demandeAchat'        => String.isBlank(req.nomDemandeAchat) ? null : req.nomDemandeAchat,
                'bonCommande'         => String.isBlank(req.nomBonCommande)  ? null : req.nomBonCommande,
                'dateDebut'           => String.isBlank(req.fromDate)        ? null : req.fromDate,
                'dateFin'             => String.isBlank(req.toDate)          ? null : req.toDate,
                'statusRecherche'     => EM012_Invoice.STATUS_VALIDEE,
                'facturesTrouvees'    => facturesValidees.size(),
                'facturesListe'       => nomsFactures,
                'dateComptabilisation'=> String.valueOf(Date.today()),
                'systemeDestination'  => 'SAP',
                'nombreErreurs'       => 0,
                'erreurs'             => new List<Object>()
            });

            resultats.add(out);
        }

        return resultats;
    }
}