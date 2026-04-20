/**
* @File Name        :  DM017_Budget
* @Description      :  Data Manager 017 : Gestion des requêtes sur l'objet Budget__c.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class DM017_Budget {
    
    private static String CLASS_NAME = 'DM017_Budget';
    
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Budget__c');
    
    /**
    * @Description      :   This method returns list of budgets by budgets ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   budgetIds => set of budget Id(s)
    * @Return           :   List<Budget__c> list of budgets
    * @Modification Log :
   
    * -------------------------------------------------------------------------------------
    **/
    public static List<Budget__c> getListByIds(Set<Id> budgetIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[budgetIds] :' + budgetIds);

        List<Budget__c> budgetList = new List<Budget__c>();

        if (budgetIds != null && budgetIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM Budget__c WHERE Id IN :budgetIds';
            budgetList = new List<Budget__c>((List<Budget__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + budgetList);
        return budgetList;
    }
    

    public static List<Budget__c> getListPossibleBudgets(Set<Id> purshaseFamCodeIds, Set<Id> costCenterIds, Set<Id> entityIds, Set<String> departements, Set<String> years){
        PAD.debugLogBegin(CLASS_NAME, 'getListOfPossibleBudgets', '[purshasFamCodeIds] :' + purshaseFamCodeIds + ' [costCenterIds] : ' + costCenterIds + ' [entityIds]: ' + entityIds + ' [departements]: ' + departements);

        List<Budget__c> budgetsList = new List<Budget__c>();

        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM Budget__c WHERE Year__c IN :years AND Entity__c IN :entityIds AND '
        + '( PurchaseFamilyCode__c IN :purshaseFamCodeIds OR CostCenter__c IN :costCenterIds OR Department__c IN :departements)';

        budgetsList = new List<Budget__c>((List<Budget__c>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getListOfPossibleBudgets', '[RESULTS] :' + budgetsList);
        return budgetsList;
    }

}