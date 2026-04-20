/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 024 - Gestion de customMetaData EmailNotificationMatrix__mdt
 */
public with sharing class EM025_EmailNotificationMatrixMdt {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<EmailNotificationMatrix__mdt> getListUsingFilters( Set<String> objectNames,Set<String> notifTypes,Set<String> countryCodes ) {
        return DM025_EmailNotificationMatrixMdt.getListUsingFilters(objectNames, notifTypes,countryCodes);
    }

    //used in testClass
    public static List<EmailNotificationMatrix__mdt> getRecordsByFilter(String filter) {
        return DM025_EmailNotificationMatrixMdt.getRecordsByFilter(filter);
    }

}