/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Datas Manager 013 - Gestion des requêtes sur l'objet Absence__c
 */
public with sharing class DM013_Absence {

    private static String CLASS_NAME = 'DM013_Absence';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Absence__c');

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Absence__c> getPlannedAndInProgressAbsencesByCurrUserId(Id currentUserId){
        String statusPlanned = EM013_Absence.STATUS_PLANNED;
        String statusInProgress = EM013_Absence.STATUS_IN_PROGRESS;
        List<Absence__c> absenceList = new List<Absence__c>();     
        
        String soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM Absence__c WHERE User__c = :currentUserId and'+
                            ' (Status__c = :statusPlanned OR Status__c = :statusInProgress ) ORDER BY StartDate__c ASC';
        absenceList = new List<Absence__c>((List<Absence__c>)Database.query(soqlQuery)); 
        
        PAD.debugLogEnd(CLASS_NAME, 'getPlannedAndInProgressAbsencesByCurrUserId', '[RESULTS] :' + absenceList);
        return absenceList;
    }


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static void insertAbsences(List<Absence__c> absences) {

        PAD.debugLogBegin(CLASS_NAME, 'insertAbsences', '[absences] :' + absences);

        if (absences != null && absences.size() > 0) {
            insert absences;
        }

        PAD.debugLogEnd(CLASS_NAME, 'insertAbsences', '[RESULTS] :' + absences);
    }

    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static void updateAbsences(List<Absence__c> absences) {

        PAD.debugLogBegin(CLASS_NAME, 'updateAbsences', '[absences] :' + absences);

        if (absences != null && absences.size() > 0) {
            ObjectUtils.updateByPassingValidation(absences);
        }

        PAD.debugLogEnd(CLASS_NAME, 'updateAbsences', '[RESULTS] :' + absences);
    }

    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static void deleteAbsences(List<Absence__c> absences) {

        PAD.debugLogBegin(CLASS_NAME, 'deleteAbsences', '[absences] :' + absences);

        if (absences != null && absences.size() > 0) {
            delete absences;
        }

        PAD.debugLogEnd(CLASS_NAME, 'deleteAbsences', '[RESULTS] :' + absences);
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static String getQueryBatchAbsences(){
        return 'SELECT '+ ALL_FIELDS + ',DelegatedUser__r.Name FROM Absence__c '+
               'WHERE StartDate__c = TODAY OR EndDate__c = YESTERDAY ';
    }
}