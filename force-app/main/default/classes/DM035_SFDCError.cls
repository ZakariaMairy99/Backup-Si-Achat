/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 035 - pou l'objet SFDCError
 */
public with sharing class DM035_SFDCError {

    private static String CLASS_NAME = 'DM035_SFDCError';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('SFDCError__c');

    /**
     * @author D&A TECHNOLOGIES
     * @date Création
     * @date Modification
     * @description
     */
    public static List<SFDCError__c> getAll() {
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');
        String soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM SFDCError__c';
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');

        return new List<SFDCError__c>((List<SFDCError__c>)Database.query(soqlQuery));
    }
}