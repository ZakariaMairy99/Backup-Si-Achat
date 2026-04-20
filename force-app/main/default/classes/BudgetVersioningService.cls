/**
* @author D&A TECHNOLOGIES
* @date Modification: 2026-01-04
* @description Service pour le clonage et l'archivage basé exclusivement sur le champ Parent_Budget__c.
*/
public with sharing class BudgetVersioningService {

    public static Id createRevision(Id budgetId) {
        String budgetObj = 'Budget__c';
        String statusField = ObjectUtils.getStatusFieldApiName(budgetObj);

        // 1. Récupération et clonage du record Budget uniquement
        String budgetFields = DM000_sObjectDescriber.constructFieldListForQueryFrom(budgetObj);
        Budget__c oldBudget = Database.query('SELECT ' + budgetFields + ' FROM Budget__c WHERE Id = :budgetId LIMIT 1');

        Budget__c newBudget = oldBudget.clone(false, true, false, false);
        
        // Logique de parenté (v0 est la racine)
        newBudget.Parent_Budget__c = (oldBudget.Parent_Budget__c != null) ? oldBudget.Parent_Budget__c : oldBudget.Id;

        // Versioning
        Integer currentV = (oldBudget.Version__c != null && oldBudget.Version__c.isNumeric()) ? Integer.valueOf(oldBudget.Version__c) : 0;
        newBudget.Version__c = String.valueOf(currentV + 1);
        
        // Reset Statut et Champs Tech
        newBudget.put(statusField, 'En cours de création'); 
        newBudget.TECH_ApprovalProcessSteps__c = null;
        newBudget.TECH_ApprovalsID__c = null;
        
        insert newBudget;

        return newBudget.Id; // Terminé, plus de lignes à cloner !
    }

    /**
    * @description Archive tous les membres de la famille (Parent + Frères) 
    * sauf le nouveau record qui vient d'être validé.
    */
    public static void archivePreviousVersions(Id newActiveBudgetId) {
        String budgetObj = 'Budget__c';
        String statusField = ObjectUtils.getStatusFieldApiName(budgetObj);
        
        // 1. Identifier la racine (Root)
        Budget__c current = [SELECT Id, Parent_Budget__c FROM Budget__c WHERE Id = :newActiveBudgetId LIMIT 1];
        Id rootId = (current.Parent_Budget__c != null) ? current.Parent_Budget__c : current.Id;

        // 2. Trouver tous les autres records de la famille qui ne sont pas encore archivés
        // Cela inclut la v0 (rootId) et toutes les autres révisions rattachées (Parent_Budget__c)
        List<Budget__c> familyToArchive = Database.query(
            'SELECT Id FROM Budget__c ' +
            'WHERE (Id = :rootId OR Parent_Budget__c = :rootId) ' +
            'AND Id != :newActiveBudgetId ' +
            'AND ' + statusField + ' != \'Archivé\''
        );
        
        if(!familyToArchive.isEmpty()) {
            for(Budget__c b : familyToArchive) {
                b.put(statusField, 'Archivé');
            }
            // Mise à jour via ObjectUtils pour bypasser les verrouillages (Soft Lock)
            ObjectUtils.updateByPassingValidation(familyToArchive);
        }
    }
    
}