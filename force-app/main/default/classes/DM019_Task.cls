/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 019 - Gestion de l'objet Task
 */
public with sharing class DM019_Task {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Task> getListByFilters(Set<Id> whatIds,Set<Id> ownerIds , String status){
		return [SELECT Id,OwnerId,WhatId,TECH_OriginalAssignedTo__c FROM Task 
                WHERE WhatId IN :whatIds and OwnerId IN :ownerIds and Status = :status];
    }

}