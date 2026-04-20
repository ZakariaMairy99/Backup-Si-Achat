/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 024 - Gestion de l'objet OrgWideEmailAddress
 */
public with sharing class EM024_OrgWideEmailAddress {
    public final static String AXA_BOITE_MAIL  = 'AXA_BoiteMail' ;

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static OrgWideEmailAddress getRecordByDisplayName( String displayName ) {
        return DM024_OrgWideEmailAddress.getListByDisplayName(new Set<String>{displayName})[0];
    }
    
    
    public static Map<String, Id> getMapDisplayNameAdressId( Set<String> displayNames ) {
        Map<String, String> mapDisplayNameAdress = new Map<String, String>();
        for(OrgWideEmailAddress wideAdress : DM024_OrgWideEmailAddress.getListByDisplayName(displayNames) ){
            mapDisplayNameAdress.put(wideAdress.DisplayName, wideAdress.Id);
        }
        return mapDisplayNameAdress;
    }

    //used in testClass
    public static List<OrgWideEmailAddress> getRecordsByFilter(String filter) {
        return DM024_OrgWideEmailAddress.getRecordsByFilter(filter);
    }
}