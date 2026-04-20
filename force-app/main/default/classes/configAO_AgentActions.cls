public class configAO_AgentActions {

    // 🔄 MIS A JOUR : Remplacement de 'Autre' par 'Dossier Complémentaire'
    private static final Set<String> VALID_CATEGORIES = new Set<String>{
        'Dossier Administratif', 
        'Dossier Technique', 
        'Dossier Financier', 
        'Dossier Complémentaire'
    };

    @InvocableMethod(label='Gérer Dossiers et Sections AO' 
                     description='Action pour ajouter/supprimer/déplacer des documents ou des sections dans la configuration.')
    public static List<ActionResult> manageAOConfig(List<ActionRequest> requests) {
        List<ActionResult> results = new List<ActionResult>();

        for (ActionRequest req : requests) {
            ActionResult res = new ActionResult();
            try {
                Appel_Offres__c ao =[SELECT Id, Files_to_Display__c FROM Appel_Offres__c WHERE Id = :req.recordId LIMIT 1];
                AOConfigWrapper config = String.isBlank(ao.Files_to_Display__c) 
                    ? new AOConfigWrapper() 
                    : (AOConfigWrapper) JSON.deserialize(ao.Files_to_Display__c, AOConfigWrapper.class);

                // Validation de catégorie (ignorée si l'action est juste de supprimer un paramètre par son nom)
                if (String.isNotBlank(req.categoryName) && !VALID_CATEGORIES.contains(req.categoryName)) {
                    res.isSuccess = false;
                    res.message = 'Erreur : La catégorie "' + req.categoryName + '" n\'est pas valide. Catégories autorisées : ' + String.join(new List<String>(VALID_CATEGORIES), ', ');
                    results.add(res);
                    continue; 
                }

                if (req.actionType == 'ADD_STANDARD') {
                    res = handleAddStandard(config, req);
                } 
                else if (req.actionType == 'REMOVE_PARAM') {
                    res = handleRemoveParam(config, req);
                }
                else if (req.actionType == 'ADD_SECTION') {
                    res = handleAddSection(config, req);
                }
                else if (req.actionType == 'REMOVE_SECTION') {
                    res = handleRemoveSection(config, req);
                }
                else if (req.actionType == 'ADD_CUSTOM_PARAM') {
                    res = handleAddCustom(config, req);
                }
                else if (req.actionType == 'MOVE_TO_SECTION') { // 🆕 NOUVELLE ACTION
                    res = handleMoveToSection(config, req);
                }

                if (res.isSuccess) {
                    ao.Files_to_Display__c = JSON.serialize(config);
                    update ao;
                }
            } catch (Exception e) {
                res.isSuccess = false;
                res.message = 'Erreur technique : ' + e.getMessage();
            }
            results.add(res);
        }
        return results;
    }

    // 🆕 Helper method to find Section ID by Name
    private static String findSectionIdByName(AOConfigWrapper config, String category, String sectionName) {
        if (String.isBlank(category) || String.isBlank(sectionName)) return null;
        if (config.sections.containsKey(category)) {
            for (AOConfigWrapper.ConfigSection s : config.sections.get(category)) {
                if (s.name.equalsIgnoreCase(sectionName)) return s.id;
            }
        }
        return null; 
    }

    // --- LOGIQUE SECTIONS ---
    private static ActionResult handleAddSection(AOConfigWrapper config, ActionRequest req) {
        ActionResult res = new ActionResult();
        if (String.isBlank(req.sectionName)) {
            res.isSuccess = false;
            res.message = 'Le nom de la section est requis.';
            return res;
        }

        if (!config.sections.containsKey(req.categoryName)) {
            config.sections.put(req.categoryName, new List<AOConfigWrapper.ConfigSection>());
        }

        AOConfigWrapper.ConfigSection newSect = new AOConfigWrapper.ConfigSection();
        newSect.id = 'sect_' + System.currentTimeMillis();
        newSect.name = req.sectionName;
        newSect.order = config.sections.get(req.categoryName).size() + 1;

        config.sections.get(req.categoryName).add(newSect);
        res.isSuccess = true;
        res.message = 'Section "' + req.sectionName + '" créée dans ' + req.categoryName;
        return res;
    }

    private static ActionResult handleAddCustom(AOConfigWrapper config, ActionRequest req) {
        ActionResult res = new ActionResult();
        
        AOConfigWrapper.ConfigDoc newDoc = new AOConfigWrapper.ConfigDoc();
        newDoc.name = req.paramName;
        newDoc.folder = req.categoryName; 
        newDoc.description = req.paramDescription;
        
        // 🆕 Dynamic Types instead of hardcoded 'File'
        newDoc.inputType = String.isNotBlank(req.inputType) ? req.inputType : 'File'; 
        newDoc.fileType = String.isNotBlank(req.fileType) ? req.fileType : '.pdf';
        
        newDoc.isStandard = false; 
        newDoc.order = config.docs.size() + 1;

        // 🆕 Assign to Section on creation
        if (String.isNotBlank(req.sectionName)) {
            newDoc.sectionId = findSectionIdByName(config, req.categoryName, req.sectionName);
        }

        config.docs.add(newDoc);
        res.isSuccess = true;
        res.message = 'Paramètre personnalisé [' + newDoc.inputType + '] "' + req.paramName + '" ajouté au ' + req.categoryName;
        return res;
    }

    // 🆕 NOUVELLE METHODE: MOVE_TO_SECTION (Le "Drag and Drop")
    private static ActionResult handleMoveToSection(AOConfigWrapper config, ActionRequest req) {
        ActionResult res = new ActionResult();
        
        if (String.isBlank(req.paramName) || String.isBlank(req.categoryName)) {
            res.isSuccess = false;
            res.message = 'Le nom du paramètre et la catégorie sont requis pour le déplacer.';
            return res;
        }

        String targetSectionId = null;
        
        // Si sectionName est fourni et n'est pas "Aucune" ou "Racine", on cherche son ID
        if (String.isNotBlank(req.sectionName) && !req.sectionName.equalsIgnoreCase('Racine') && !req.sectionName.equalsIgnoreCase('Aucune')) {
            targetSectionId = findSectionIdByName(config, req.categoryName, req.sectionName);
            if (targetSectionId == null) {
                res.isSuccess = false;
                res.message = 'Erreur : Section "' + req.sectionName + '" introuvable dans ' + req.categoryName;
                return res;
            }
        }

        Boolean found = false;
        for (AOConfigWrapper.ConfigDoc doc : config.docs) {
            if (doc.name.equalsIgnoreCase(req.paramName)) {
                doc.sectionId = targetSectionId; // Applique le nouvel ID de section (ou null)
                doc.folder = req.categoryName;   // S'assure que le dossier parent est bien mis à jour
                found = true;
                break;
            }
        }

        if (found) {
            res.isSuccess = true;
            String dest = targetSectionId == null ? 'la racine du dossier' : 'la section "' + req.sectionName + '"';
            res.message = 'Le document "' + req.paramName + '" a été déplacé avec succès vers ' + dest + '.';
        } else {
            res.isSuccess = false;
            res.message = 'Erreur : Document "' + req.paramName + '" introuvable.';
        }
        
        return res;
    }

    private static ActionResult handleRemoveSection(AOConfigWrapper config, ActionRequest req) {
        ActionResult res = new ActionResult();
        for (String cat : config.sections.keySet()) {
            List<AOConfigWrapper.ConfigSection> sects = config.sections.get(cat);
            for (Integer i = 0; i < sects.size(); i++) {
                if (sects[i].name == req.sectionName) {
                    String sId = sects[i].id;
                    sects.remove(i);
                    for (AOConfigWrapper.ConfigDoc d : config.docs) {
                        if (d.sectionId == sId) d.sectionId = null;
                    }
                    res.isSuccess = true;
                    res.message = 'Section supprimée.';
                    return res;
                }
            }
        }
        res.isSuccess = false;
        res.message = 'Section introuvable.';
        return res;
    }

    private static ActionResult handleAddStandard(AOConfigWrapper config, ActionRequest req) {
        ActionResult res = new ActionResult();
        for (AOConfigWrapper.ConfigDoc doc : config.docs) {
            if (doc.name == req.paramName) {
                res.isSuccess = true;
                res.message = 'Le document "' + req.paramName + '" est déjà présent.';
                return res;
            }
        }

        List<AO_UploadFile__mdt> metaList =[SELECT MasterLabel, Type_de_Document__c, Description__c, input_type__c, Type_de_Fichier__c 
                                            FROM AO_UploadFile__mdt WHERE MasterLabel = :req.paramName LIMIT 1];
        
        if (metaList.isEmpty()) {
            res.isSuccess = false;
            res.message = 'Erreur : Le document "' + req.paramName + '" n\'est pas dans le catalogue standard.';
            return res;
        }

        AO_UploadFile__mdt meta = metaList[0];
        AOConfigWrapper.ConfigDoc newDoc = new AOConfigWrapper.ConfigDoc();
        newDoc.name = meta.MasterLabel;
        newDoc.folder = meta.Type_de_Document__c;
        newDoc.description = meta.Description__c;
        newDoc.inputType = meta.input_type__c != null ? meta.input_type__c : 'File';
        newDoc.fileType = meta.Type_de_Fichier__c != null ? meta.Type_de_Fichier__c : '.pdf';
        newDoc.isStandard = true;
        newDoc.order = config.docs.size() + 1;

        // 🆕 Assign to Section on creation
        if (String.isNotBlank(req.sectionName)) {
            newDoc.sectionId = findSectionIdByName(config, req.categoryName, req.sectionName);
        }
        
        config.docs.add(newDoc);
        res.isSuccess = true;
        res.message = 'Ajouté avec succès.';
        return res;
    }

    // --- SUPPRESSION SÉCURISÉE PAR NOM OU PAR NUMÉRO D'AFFICHAGE ---
    private static ActionResult handleRemoveParam(AOConfigWrapper config, ActionRequest req) {
        ActionResult res = new ActionResult();
        String targetName = req.paramName;

        // 1. Si l'Agent donne un numéro comme "4.1.1", on cherche le vrai nom du document !
        if (String.isNotBlank(req.displayOrder)) {
            List<Map<String, Object>> structuredData = ConfigurationAO_Controller.getStructuredConfig(req.recordId);
            for (Map<String, Object> folder : structuredData) {
                List<Object> sections = (List<Object>)folder.get('sections');
                for (Object sectObj : sections) {
                    Map<String, Object> section = (Map<String, Object>)sectObj;
                    List<Object> params = (List<Object>)section.get('params');
                    for (Object paramObj : params) {
                        Map<String, Object> param = (Map<String, Object>)paramObj;
                        if (req.displayOrder == (String)param.get('displayOrder')) {
                            targetName = (String)param.get('name'); // Vrai nom trouvé !
                            break;
                        }
                    }
                }
            }
        }

        // 2. Suppression sécurisée par le Nom (targetName)
        if (String.isNotBlank(targetName)) {
            for (Integer i = 0; i < config.docs.size(); i++) {
                if (config.docs[i].name.equalsIgnoreCase(targetName)) {
                    String removedName = config.docs[i].name;
                    config.docs.remove(i);
                    res.isSuccess = true;
                    res.message = 'Le document "' + removedName + '" a été supprimé avec succès.';
                    return res;
                }
            }
        }
        
        res.isSuccess = false;
        res.message = 'Erreur : Document introuvable. Veuillez préciser le nom exact ou le numéro d\'affichage (ex: 4.1.1).';
        return res;
    }

    public class ActionResult {
        @InvocableVariable(label='Succès' description='Indique si l\'opération a réussi.')
        public Boolean isSuccess;

        @InvocableVariable(label='Message' description='Message de résultat.')
        public String message;
    }

    public class ActionRequest {
        @InvocableVariable(required=true label='ID Enregistrement' description='L\'ID technique de l\'Appel d\'Offre à modifier.')
        public Id recordId;

        // 🆕 Mise à jour de la description pour inclure MOVE_TO_SECTION
        @InvocableVariable(required=true label='Type d\'Action' description='ADD_STANDARD, ADD_CUSTOM_PARAM, REMOVE_PARAM, ADD_SECTION, REMOVE_SECTION, MOVE_TO_SECTION.')
        public String actionType;

        @InvocableVariable(label='Nom du Paramètre' description='Nom du document.')
        public String paramName;

        @InvocableVariable(label='Numéro d\'affichage (ex: 4.1.1)' description='Le numéro exact affiché à l\'écran pour suppression (ex: 1.1, 4.1.1).')
        public String displayOrder;

        @InvocableVariable(label='Nom de la Section' description='Le nom de la section cible.')
        public String sectionName;

        @InvocableVariable(label='Description' description='Note pour ADD_CUSTOM_PARAM.')
        public String paramDescription;

        @InvocableVariable(label='Catégorie' description='Valeurs : Dossier Administratif, Dossier Technique, Dossier Financier ou Dossier Complémentaire.')
        public String categoryName;

        // 🆕 NOUVELLES VARIABLES POUR LES TYPES DE PARAMÈTRES
        @InvocableVariable(label='Type de saisie (inputType)' description='Valeurs autorisées : File, String, Checkbox. Défaut : File.')
        public String inputType;

        @InvocableVariable(label='Type de fichier (fileType)' description='Ex : .pdf, .xlsx, .csv. Défaut : .pdf.')
        public String fileType;
    }
}