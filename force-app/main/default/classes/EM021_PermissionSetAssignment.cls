/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 021 - Gestion de l'objet PermissionSetAssignment
 */
public with sharing class EM021_PermissionSetAssignment {
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Map<Id,PermissionSetAssignment> getMapPerSetAssByUsrId( Id permissionSetId , Set<Id> assigneeIds ) {
        Map<Id,PermissionSetAssignment> mapPerSetAssByUserId = new Map<Id,PermissionSetAssignment>();

        for ( PermissionSetAssignment perSetAss : DM021_PermissionSetAssignment.getListByPerSetIdAndAssigneeId(permissionSetId,assigneeIds) ) {
            mapPerSetAssByUserId.put( perSetAss.AssigneeId , perSetAss);
        }
        
        return mapPerSetAssByUserId;
    }
}