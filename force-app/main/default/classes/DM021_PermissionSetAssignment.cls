/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 021 - Gestion des requêtes sur l'objet PermissionSetAssignment
 */
public with sharing class DM021_PermissionSetAssignment {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<PermissionSetAssignment> getListByPerSetIdAndAssigneeId( Id permissionSetId , Set<Id> assigneeIds ) {
        return [SELECT Id,AssigneeId 
                FROM PermissionSetAssignment
                WHERE PermissionSetId =:permissionSetId AND AssigneeId IN : assigneeIds];
    }
}