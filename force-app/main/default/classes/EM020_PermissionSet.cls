/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 020 - Gestion de l'objet PermissionSet
 */
public with sharing class EM020_PermissionSet {

    public final static String SI_ACHAT_CIMA  = 'SI_Achat_CIMA' ;
    public final static String SI_ACHAT_MAROC = 'SI_Achat_Maroc';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Id getIdByName( String permissionSetName ) {
        return DM020_PermissionSet.getByName(permissionSetName).Id;
    }

}