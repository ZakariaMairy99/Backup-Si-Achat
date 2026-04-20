/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 020 - Gestion des requêtes sur l'objet PermissionSet
 */
public with sharing class DM020_PermissionSet {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création
     * @date Modification
     * @description
     */
    public static PermissionSet getByName( String permissionSetName ) {
        return [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName Limit 1];
    }
}