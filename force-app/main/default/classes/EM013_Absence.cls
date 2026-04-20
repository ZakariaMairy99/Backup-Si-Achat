/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entity Manager 013 - Gestion de l'objet Absence__c
 */
public with sharing class EM013_Absence {

   public final static String STATUS_PLANNED = 'Prévue';
   public final static String STATUS_IN_PROGRESS = 'En cours';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Absence__c> getPlannedAndInProgressAbsencesByCurrUserId(){
        return DM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId(UserInfo.getUserId());
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création
     * @date Modification
     * @description
     */
    public static void insertAbsences(List<Absence__c> absences){
        DM013_Absence.insertAbsences(absences);
    }
   
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static void updateAbsences(List<Absence__c> absences){
        DM013_Absence.updateAbsences(absences);
    }
   
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static void deleteAbsences(List<Absence__c> absences){
        DM013_Absence.deleteAbsences(absences);
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static String getQueryBatchAbsences(){
        return DM013_Absence.getQueryBatchAbsences();
    }
}