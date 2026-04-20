/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Class Used as a Controller for LTNG016_declareAbsence (cmp)
 */
public with sharing class AbsenceDeclarationController {
    
    @AuraEnabled
    public static User getLoggedInUser(){
        User loggedInUser;
        try {
            Id loggedInUserId = UserInfo.getUserId();
            List<User> users = EM010_User.getListByIds(new Set<Id> {loggedInUserId});
            if(!users.isEmpty() && users.size() > 0){
                loggedInUser = users[0];
            }
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
        
        return loggedInUser;
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant de chercher toutes les absences qui sont déclarées en cours ou prévues
     * @return List<Absence__c> list of Absence__c
     */
    @AuraEnabled
	public static List<Absence__c> getPlannedAndInProgressAbsencesByCurrUserId() {
        return EM013_Absence.getPlannedAndInProgressAbsencesByCurrUserId();
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant de trouver soit le "user" ou "group" selon l'id et apiName d'objet 
     * @param recordId l'id de (user ou group)
     * @param objectApi String apiName d'objet (User ou Group)
     * @return Object 
     */
    @AuraEnabled
	public static Object getUserOrGrpById(Id recordId , String objectApi) {
        return ObjectUtils.getRecordByIdAndObjApiName(recordId , objectApi);
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant d'ajouter une nouvelle absence 
     * @param newAbsence l'absence qu'on veut creer
     */
    @AuraEnabled
	public static void createAbsence(Absence__c newAbsence) {
            newAbsence.User__c = UserInfo.getUserId();
            try{
                EM013_Absence.insertAbsences(new List<Absence__c>{newAbsence});
            }catch(Exception e){
                throw new AuraHandledException('Une erreur s\'est produite: '
                + e.getLineNumber() + ' : ' + e.getMessage());
            }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant de modifier une absence     
     * @param absence l'absence qu'on veut modifier
     */
    @AuraEnabled
	public static void updateAbsence(Absence__c absence) { 
            try{
                EM013_Absence.updateAbsences(new List<Absence__c>{absence});
            }catch(Exception e){
                throw new AuraHandledException('Une erreur s\'est produite: '
                + e.getLineNumber() + ' : ' + e.getMessage());
            }
    }


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant de supprimer une absence     
     * @param absence l'absence qu'on veut supprimer
     */
    @AuraEnabled
	public static void deleteAbsence(Absence__c absence) { 
            try{
                EM013_Absence.deleteAbsences(new List<Absence__c>{absence});
            }catch(Exception e){
                throw new AuraHandledException('Une erreur s\'est produite: '
                + e.getLineNumber() + ' : ' + e.getMessage());
            }
    }
}