/**
 * @author D&A TECHNOLOGIES
 * @date Création
 * @date Modification
 * @description Entite Manager 025 - Gestion de l'objet EmailTemplate
 */
public with sharing class EM026_EmailTemplate {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création
     * @date Modification
     * @description
     */
    public static List<EmailTemplate> getListByDeveloperName( Set<String> templateNames ) {
        return DM026_EmailTemplate.getListByDeveloperName(templateNames);
    }

    //used in testClass
    public static List<EmailTemplate> getRecordsByFilter(String filter) {
        return DM026_EmailTemplate.getRecordsByFilter(filter);
    }

}