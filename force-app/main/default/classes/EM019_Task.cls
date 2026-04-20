/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 019 - Gestion de l'objet Task
 */
public with sharing class EM019_Task {

    public final static String STATUS_OPEN = 'Open';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Task> getListByFilters(Set<Id> whatIds,Set<Id> ownerIds , String status){
		return DM019_Task.getListByFilters(whatIds, ownerIds , status);
    }

}