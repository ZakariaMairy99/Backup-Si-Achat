public class configAO_ListCurrentConfig {

    @InvocableMethod(label='Lister Configuration Actuelle de l\'AO' 
                     description='Récupère la configuration structurée (Dossiers > Sections > Params) et la formate pour le chat.')
    public static List<ConfigOutput> execute(List<ConfigRequest> requests) {
        List<ConfigOutput> results = new List<ConfigOutput>();

        for (ConfigRequest req : requests) {
            ConfigOutput out = new ConfigOutput();
            
            // Appel à la méthode du contrôleur principal qui gère la hiérarchie et la numérotation (1.1.1)
            List<Map<String, Object>> structuredData = ConfigurationAO_Controller.getStructuredConfig(req.recordId);
            
            if (structuredData.isEmpty()) {
                out.formattedConfig = 'Aucun document n\'est encore configuré pour cet Appel d\'Offre. 📂';
            } else {
                List<String> lines = new List<String>();

                for (Map<String, Object> folder : structuredData) {
                    // Titre du dossier
                    lines.add('### 📁 ' + (String)folder.get('displayName')); 
                    
                    List<Object> sections = (List<Object>)folder.get('sections');
                    for (Object sectObj : sections) {
                        Map<String, Object> section = (Map<String, Object>)sectObj;
                        
                        // Si c'est une section nommée, on l'affiche
                        if ((Boolean)section.get('isNamedSection')) {
                            lines.add('\n**🗂️ Section : ' + (String)section.get('sectionName') + '**');
                        }   
                        
                        List<Object> params = (List<Object>)section.get('params');
                        for (Object paramObj : params) {
                            Map<String, Object> param = (Map<String, Object>)paramObj;
                            
                            String displayOrder = (String)param.get('displayOrder');
                            String name = (String)param.get('name');
                            String inputType = (String)param.get('inputType');
                            
                            // Déterminer l'icône selon le type de saisie
                            String icon = '📄'; // Fichier par défaut
                            if (inputType == 'String') {
                                icon = '📝'; // Champ texte
                            } else if (inputType == 'Checkbox') {
                                icon = '✅'; // Case à cocher
                            }
                            
                            // Format final : -[1.1.2] 📄 Nom du document
                            lines.add('- [' + displayOrder + '] ' + icon + ' ' + name);
                        }
                    }
                    lines.add(''); // Saut de ligne entre dossiers
                }
                out.formattedConfig = String.join(lines, '\n');
            }
            results.add(out);
        }
        return results;
    }

    public class ConfigRequest {
        @InvocableVariable(required=true 
                           label='ID Appel d\'Offre' 
                           description='L\'ID technique de l\'Appel d\'Offre (Appel_Offres__c).')
        public Id recordId;
    }

    public class ConfigOutput {
        @InvocableVariable(label='Configuration Formatée' 
                           description='Texte Markdown structuré montrant les documents groupés par dossier avec leurs numéros d\'ordre.')
        public String formattedConfig;
    }
}