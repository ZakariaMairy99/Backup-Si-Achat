/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 035 - Gestion de l'objet SFDCError
 */
public with sharing class EM035_SFDCError {

    public final static String STATUS_OPEN = 'Open';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création
     * @date Modification
     * @description
     */
    public static List<SFDCError__c> getAll() {
        return DM035_SFDCError.getAll();
    }
}