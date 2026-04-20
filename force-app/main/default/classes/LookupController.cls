/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description class pour obtenir "lookup field values" de n'import quel objet selon des filtres 
*/
public class LookupController {

    @AuraEnabled(cacheable=true)
    public static List<sObject> lookUp(String searchTerm, String objectName, String filters, String recordId, String fields) {
        return ObjectUtils.lookUpSearch(searchTerm, objectName, filters,  recordId, fields);  
    }
}