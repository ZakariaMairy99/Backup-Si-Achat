/**
* @File Name        :  EM017_Budget
* @Description      :  Entity Manager 017 : Gestion de l'objet Budget__c.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class EM017_Budget {
    
    private static String CLASS_NAME = 'EM017_Budget';
    public final static String STATUS_ACTIVE = 'Actif';
    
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

        List<Budget__c> budgetList = DM017_Budget.getListByIds(budgetIds);

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + budgetList);
        return budgetList;
    }
    
    public static List<Budget__c> getListPossibleBudgets(Set<Id> purshaseFamCodeIds, Set<Id> costCenterIds, Set<Id> entityIds, Set<String> departements, Set<String> years){
        PAD.debugLogBegin(CLASS_NAME, 'getListOfPossibleBudgets', '[purshasFamCodeIds] :' + purshaseFamCodeIds + ' [costCenterIds] : ' + costCenterIds + ' [entityIds]: ' + entityIds + ' [departements]: ' + departements);

        List<Budget__c> budgetsList = DM017_Budget.getListPossibleBudgets(purshaseFamCodeIds, costCenterIds, entityIds, departements, years);

        PAD.debugLogEnd(CLASS_NAME, 'getListOfPossibleBudgets', '[RESULTS] :' + budgetsList);
        return budgetsList;
    }
    

}