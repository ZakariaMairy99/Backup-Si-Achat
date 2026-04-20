public class configAO_FileChecker {

    @InvocableMethod(label='Vérifier Documents Obligatoires AO' 
                     description='Vérifie si le Cahier des Prescriptions (CPS) et le Règlement de Consultation (RC) sont bien téléchargés.')
    public static List<FileCheckResult> checkRequiredFiles(List<Id> recordIds) {
        List<FileCheckResult> results = new List<FileCheckResult>();

        for (Id aoId : recordIds) {
            FileCheckResult res = new FileCheckResult();
            
            // 1. Rechercher les fichiers liés à l'AO
            List<ContentDocumentLink> links = [SELECT ContentDocument.Title 
                                              FROM ContentDocumentLink 
                                              WHERE LinkedEntityId = :aoId];
            
            Boolean hasCPS = false;
            Boolean hasRC = false;
            
            for (ContentDocumentLink link : links) {
                String title = link.ContentDocument.Title.toLowerCase();
                if (title.contains('prescription') || title.contains('cps')) hasCPS = true;
                if (title.contains('reglement') || title.contains('consultation') || title.contains('rc')) hasRC = true;
            }

            // 2. Préparer le diagnostic
            res.isComplete = (hasCPS && hasRC);
            List<String> missing = new List<String>();
            if (!hasCPS) missing.add('Cahier des prescriptions spéciales');
            if (!hasRC) missing.add('Règlement de consultation');
            
            res.missingFilesList = String.join(missing, ', ');
            res.message = res.isComplete 
                ? 'Tous les documents obligatoires sont présents. ✅' 
                : 'Il manque les documents suivants : ' + res.missingFilesList + '. ⚠️';
            
            results.add(res);
        }
        return results;
    }

    public class FileCheckResult {
    @InvocableVariable(
        label='Dossier Complet' 
        description='Indique True si le Cahier des prescriptions (CPS) ET le Règlement de consultation (RC) ont été détectés.'
    ) 
    public Boolean isComplete;

    @InvocableVariable(
        label='Documents Manquants' 
        description='Liste textuelle des noms des documents obligatoires qui n\'ont pas encore été téléchargés.'
    ) 
    public String missingFilesList;

    @InvocableVariable(
        label='Message de Diagnostic' 
        description='Phrase de synthèse prête à être affichée à l\'utilisateur pour lui expliquer l\'état de son dossier.'
    ) 
    public String message;
}
}