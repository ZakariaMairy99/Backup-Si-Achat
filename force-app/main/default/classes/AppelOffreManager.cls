public with sharing class AppelOffreManager {

    // ==========================================
    // 1. INPUTS: The "Menu" for the Agent
    // ==========================================
    public class Request {
        @InvocableVariable(label='Action Type' description='COMMANDS: "CREATE", "UPDATE_STATUS", "CONVERT_DA", "SEARCH_PO", "SEARCH_SUPPLIER", "SEARCH_AO", "APPROVAL_INIT_STEPS", "APPROVAL_SUBMIT", "APPROVAL_APPROVE", "APPROVAL_REJECT", "APPROVAL_VALIDATE_CURRENT_APPROVER"' required=true)
        public String actionType;

        @InvocableVariable(label='Objet Cible API' description='API name de l\'objet cible (ex: Appel_Offres__c, PurchaseOrder__c, Account)')
        public String objectApiName;

        @InvocableVariable(label='Nom du Record Cible' description='Nom du record cible pour update, recherche exacte, approbation, conversion')
        public String recordName;

        @InvocableVariable(label='Description AO (Rich Text)' description='Description riche de l\'Appel d\'Offre (HTML/texte) - obligatoire pour CREATE')
        public String description;

        @InvocableVariable(label='Demande Achat Nom' description='Nom de la Demande Achat liée (PurchaseOrder__c) pour CREATE')
        public String demandeAchatName;

        @InvocableVariable(label='Date Limite Réponse' description='Date limite de réponse de l\'Appel d\'Offre (CREATE)')
        public Date deadline;

        @InvocableVariable(label='Nouveau Statut' description='Status to update to (e.g., "Validé", "Publié")')
        public String newStatus;

        @InvocableVariable(label='Record Type' description='DeveloperName du Record Type à filtrer (optionnel pour SEARCH_*)')
        public String recordTypeName;

        @InvocableVariable(label='Mot-clé Recherche' description='Recherche sur le nom du record (LIKE)')
        public String keyword;

        @InvocableVariable(label='Nombre max résultats' description='Nombre de résultats max (1-50)')
        public Integer maxResults;

        @InvocableVariable(label='Commentaire Approbation' description='Commentaire pour soumission/approbation/rejet')
        public String comment;
        
        // ADD MORE FIELDS HERE IF NEEDED (e.g., Description, Category...)
    }

    // ==========================================
    // 2. OUTPUTS: What the Agent says back
    // ==========================================
    public class Response {
        @InvocableVariable(label='Message' description='Success or Error message')
        public String message;

        @InvocableVariable(label='Result Record ID' description='The ID of the created/updated record')
        public String recordId;

        @InvocableVariable(label='Succès'   description='Indique si l\'action a réussi ou échoué')
        public Boolean success;

        @InvocableVariable(label='Objet' description='API name de l\'objet concerné par la réponse')
        public String objectApiName;

        @InvocableVariable(label='Nombre de résultats' description='Nombre total de résultats trouvés pour les actions de recherche')
        public Integer totalFound;

        @InvocableVariable(label='Premier ID' description='ID du premier record trouvé (pour les recherches)')
        public String firstRecordId;

        @InvocableVariable(label='Résultats JSON' description='JSON des résultats de recherche')
        public String recordsJson;

        @InvocableVariable(label='Validation' description='Message de validation pour approbation')
        public String validationMessage;
    }

    // ==========================================
    // 3. MAIN ROUTER (The Invocable Method)
    // ==========================================
    @InvocableMethod(label='Agentforce - Gestion AO, Recherche et Approbation' description='Actions: CREATE, UPDATE_STATUS, CONVERT_DA, SEARCH_PO, SEARCH_SUPPLIER, SEARCH_AO, APPROVAL_INIT_STEPS, APPROVAL_SUBMIT, APPROVAL_APPROVE, APPROVAL_REJECT, APPROVAL_VALIDATE_CURRENT_APPROVER.')
    public static List<Response> handleRequest(List<Request> requests) {
        List<Response> responses = new List<Response>();

        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            try {
                if (req == null || String.isBlank(req.actionType)) {
                    throw new CustomException('Action Type est obligatoire.');
                }
                // ROUTING LOGIC (Switch Statement)
                switch on req.actionType.trim().toUpperCase() {
                    when 'CREATE' {
                        res = toResponse(AppelOffreActionService.createAO(req.description, req.demandeAchatName, req.deadline));
                    }
                    when 'UPDATE_STATUS' {
                        res = toResponse(AppelOffreActionService.updateStatusByName(req.objectApiName, req.recordName, req.newStatus));
                    }
                    when 'CONVERT_DA' {
                        res = toResponse(AppelOffreActionService.convertDAtoAO(req.recordName));
                    }
                    when 'SEARCH_PO' {
                        res = toResponse(AppelOffreSearchService.searchByObject('PurchaseOrder__c', req.keyword, req.recordName, req.newStatus, req.recordTypeName, req.maxResults));
                    }
                    when 'SEARCH_SUPPLIER' {
                        res = toResponse(AppelOffreSearchService.searchByObject('Account', req.keyword, req.recordName, req.newStatus, req.recordTypeName, req.maxResults));
                    }
                    when 'SEARCH_AO' {
                        res = toResponse(AppelOffreSearchService.searchByObject('Appel_Offres__c', req.keyword, req.recordName, req.newStatus, req.recordTypeName, req.maxResults));
                    }
                    when 'APPROVAL_INIT_STEPS' {
                        res = toResponse(AppelOffreApprovalService.runApproval(resolveRecordIdByName(req, 'Appel_Offres__c'), req.comment, 'INIT_STEPS'));
                    }
                    when 'APPROVAL_SUBMIT' {
                        res = toResponse(AppelOffreApprovalService.runApproval(resolveRecordIdByName(req, 'Appel_Offres__c'), req.comment, 'SUBMIT'));
                    }
                    when 'APPROVAL_APPROVE' {
                        res = toResponse(AppelOffreApprovalService.runApproval(resolveRecordIdByName(req, 'Appel_Offres__c'), req.comment, 'APPROVE'));
                    }
                    when 'APPROVAL_REJECT' {
                        res = toResponse(AppelOffreApprovalService.runApproval(resolveRecordIdByName(req, 'Appel_Offres__c'), req.comment, 'REJECT'));
                    }
                    when 'APPROVAL_VALIDATE_CURRENT_APPROVER' {
                        res = toResponse(AppelOffreApprovalService.runApproval(resolveRecordIdByName(req, 'Appel_Offres__c'), req.comment, 'VALIDATE_CURRENT_APPROVER'));
                    }
                    when else {
                        throw new CustomException('Action Type unknown: ' + req.actionType);
                    }
                }
            } catch (Exception e) {
                res.success = false;
                res.message = 'ERREUR: ' + e.getMessage();
            }
            responses.add(res);
        }
        return responses;
    }

    private static String resolveRecordIdByName(Request req, String defaultObjectApiName) {
        if (req == null || String.isBlank(req.recordName)) {
            throw new CustomException('Le nom du record cible est obligatoire.');
        }

        String objectApiName = String.isBlank(req.objectApiName) ? defaultObjectApiName : req.objectApiName.trim();
        if (String.isBlank(objectApiName)) {
            throw new CustomException('L\'objet cible est obligatoire.');
        }

        if (!Schema.getGlobalDescribe().containsKey(objectApiName)) {
            throw new CustomException('Objet invalide: ' + objectApiName);
        }

        String normalizedName = req.recordName.trim();
        List<SObject> records = Database.query(
            'SELECT Id, Name FROM ' + objectApiName +
            ' WHERE Name = :normalizedName ORDER BY LastModifiedDate DESC LIMIT 2'
        );

        if (records.isEmpty()) {
            throw new CustomException('Aucun record trouvé pour ' + objectApiName + ' avec le nom: ' + normalizedName + '.');
        }
        if (records.size() > 1) {
            throw new CustomException('Plusieurs records trouvés pour ' + objectApiName + ' avec le nom: ' + normalizedName + '. Veuillez fournir un nom unique.');
        }

        return String.valueOf(records[0].get('Id'));
    }

    private static Response toResponse(AppelOffreRouterResult result) {
        Response res = new Response();
        if (result == null) {
            res.success = false;
            res.message = 'ERREUR: résultat vide.';
            return res;
        }
        res.success = result.success;
        res.message = result.message;
        res.recordId = result.recordId;
        res.objectApiName = result.objectApiName;
        res.totalFound = result.totalFound;
        res.firstRecordId = result.firstRecordId;
        res.recordsJson = result.recordsJson;
        res.validationMessage = result.validationMessage;
        return res;
    }

    public class CustomException extends Exception {}



    /*actions autorisées:
    CREATE, 
    UPDATE_STATUS, 
    CONVERT_DA, 
    SEARCH_PO, 
    SEARCH_SUPPLIER, 
    SEARCH_AO, 
    APPROVAL_INIT_STEPS,
     APPROVAL_SUBMIT, 
     APPROVAL_APPROVE, 
     PPROVAL_REJECT, 
     APPROVAL_VALIDATE_CURRENT_APPROVER. 
     1. Vérification du contexte (Demande d'Achat cible) : Si l'utilisateur demande de créer un appel d'offre sans spécifier la Demande d'Achat de base (par exemple, s'il ne dit pas "depuis cette DA", "pour cette demande", ou s'il n'est pas sur la page de l'enregistrement), tu dois obligatoirement lui demander le nom ou l'ID de la Demande d'Achat concernée avant de continuer.
     2. Collecte des informations obligatoires : Avant d'exécuter l'action de création d'un appel d'offre, tu dois obligatoirement demander à l'utilisateur : Type d'AO : Demande s'il s'agit d'un appel d'offre "Restreint" ou "Publique" (Ouvert). Date limite : La date limite de réponse souhaitée. Description : Une description détaillée de l'appel d'offre. 
     3. Mapping technique (CRITIQUE pour le Record Type) : Si l'utilisateur indique "Restreint", tu dois obligatoirement assigner la valeur exacte Appel_d_offres_restreint à la variable recordTypeDeveloperName (ou Type d'AO). Si l'utilisateur indique "Ouvert" ou "Publique", tu dois obligatoirement assigner la valeur exacte Appel_d_offres_ouvert à la variable recordTypeDeveloperName (ou Type d'AO). 
     4. Règles de formatage strictes pour la réponse finale : Ne montre JAMAIS l'ID technique Salesforce (la valeur qui commence par "a03...") dans le texte de ta réponse. Utilise le message de succès retourné par l'action (qui contient le vrai nom généré, par exemple : AO-00045). Ajoute toujours un lien Markdown cliquable sur le nom de l'appel d'offre généré pour que l'utilisateur puisse y accéder (ex: [AO-00045](/lightning/r/Appel_Offres__c/a03.../view)), en utilisant l'ID technique uniquement en arrière-plan. N'affiche jamais l'ID en texte brut. */
}