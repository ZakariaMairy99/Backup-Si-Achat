public class configAO_MetadataProvider {

    @InvocableMethod(label='Obtenir Catalogue Documents Standards' 
                     description='Récupère la liste de tous les documents types disponibles dans les métadonnées pour chaque dossier.')
    public static List<CatalogResult> getStandardDocsCatalog(List<CatalogRequest> requests) {
        List<CatalogResult> results = new List<CatalogResult>();

        List<AO_UploadFile__mdt> allMeta =[SELECT MasterLabel, Type_de_Document__c, Description__c 
                                           FROM AO_UploadFile__mdt 
                                           ORDER BY Type_de_Document__c ASC, MasterLabel ASC];

        for (CatalogRequest req : requests) {
            CatalogResult res = new CatalogResult();
            List<String> formattedList = new List<String>();

            for (AO_UploadFile__mdt m : allMeta) {
                if (String.isBlank(req.targetCategory) || m.Type_de_Document__c == req.targetCategory) {
                    formattedList.add('[' + m.Type_de_Document__c + '] ' + m.MasterLabel + ' : ' + m.Description__c);
                }
            }
            
            res.availableDocs = String.join(formattedList, '\n');
            results.add(res);
        }
        return results;
    }

    public class CatalogRequest {
        // 🔄 MIS A JOUR de la description pour l'Agent
        @InvocableVariable(label='Catégorie spécifique' description='Optionnel. Filtrer par : Dossier Administratif, Dossier Technique, Dossier Financier ou Dossier Complémentaire.')
        public String targetCategory;
    }

    public class CatalogResult {
        @InvocableVariable(label='Liste des documents' description='Texte contenant la liste des documents disponibles et leurs descriptions.')
        public String availableDocs;
    }
}