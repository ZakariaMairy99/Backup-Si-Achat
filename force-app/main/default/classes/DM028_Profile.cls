/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 028 - Gestion des requêtes sur l'objet Profile
 */
public with sharing class DM028_Profile {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Profile getAdminProfile() {
        return [SELECT Id, name FROM Profile WHERE name LIKE '%admin%' ORDER BY CreatedDate ASC LIMIT 1];
    }
}