/**
* @File Name        :  SM018_ManageBudgets
* @Description      :  Service Manager 018 for budgets.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Service Manager
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public class SM018_ManageBudgets {
    
    
    public static void updateLinesWithBudget(List<SObject> mapLines, Savepoint sp){


        Set<Id> purshasFamCodeIds = new Set<Id>();
        Set<Id> costCenterIds = new Set<Id>();
        Set<Id> entityIds = new Set<Id>();
        Set<String> departements = new Set<String>();
        Set<String> years = new Set<String>();
        
        List<Budget__c> purchaseFamCodeBudgets = new List<Budget__c>();
        List<Budget__c> purchaseCostCenterBudgets = new List<Budget__c>();
        List<Budget__c> costCenterBudgets = new List<Budget__c>();
        List<Budget__c> departementBudgets = new List<Budget__c>();
        
        Map<Id, Budget__c> mapBudgetsToUpate = new Map<Id,Budget__c>();
        
        for(SObject line : mapLines){
            purshasFamCodeIds.add( (Id)line.get('PurchaseFamilyCode__c'));
            costCenterIds.add( (Id)line.get('CostCenter__c'));
            entityIds.add( (Id)line.get('Entity__c') );
            years.add( (String)line.get('TECH_BudgetYear__c'));
        }

        Map<Id, CostCenter__c> costCenters = EM036_CostCenter.getMapByIds(costCenterIds);
        for( CostCenter__c costCenter : costCenters.values() ){
            if( !String.isEmpty(costCenter.Department__c) ){
                departements.add(costCenter.Department__c);
            }
        }        
        
        for(Budget__c budget : EM017_Budget.getListPossibleBudgets(purshasFamCodeIds, costCenterIds, entityIds, departements, years)){
            if(!String.isEmpty(budget.PurchaseFamilyCode__c) && !String.isEmpty(budget.CostCenter__c)){
                purchaseCostCenterBudgets.add(budget);
            }else if(!String.isEmpty(budget.PurchaseFamilyCode__c) && String.isEmpty(budget.CostCenter__c)){
                purchaseFamCodeBudgets.add(budget);
            }else if(String.isEmpty(budget.PurchaseFamilyCode__c) && !String.isEmpty(budget.CostCenter__c)){
                costCenterBudgets.add(budget);
            }else if(String.isEmpty(budget.PurchaseFamilyCode__c) && String.isEmpty(budget.CostCenter__c) && !String.isEmpty(budget.Department__c)){
                departementBudgets.add(budget);
            }
        }

        for(SObject line : mapLines){
            Decimal ttcAmount = (Decimal)line.get('HTAmount__c') + (Decimal)line.get('TECH_TVAAmount__c');
            Decimal ttcAmountConverted = SM020_ManageCurrencies.convertToUserCurrency( ttcAmount, (String)line.get('CurrencyIsoCode'));
            Budget__c lineBudget = null;
            
            String lineBudgetYear = (String)line.get('TECH_BudgetYear__c');
           
            for (Budget__c budget : purchaseCostCenterBudgets) {
                if( lineBudgetYear == budget.Year__c && (Id)line.get('Entity__c') == budget.Entity__c && (Id)line.get('PurchaseFamilyCode__c') == budget.PurchaseFamilyCode__c && (Id)line.get('CostCenter__c') == budget.CostCenter__c ){
                    lineBudget = budget;
                    break;
                }
            }
            if(lineBudget == null){
                for (Budget__c budget : purchaseFamCodeBudgets) {
                    if( lineBudgetYear == budget.Year__c && (Id)line.get('Entity__c') == budget.Entity__c &&  (Id)line.get('PurchaseFamilyCode__c') == budget.PurchaseFamilyCode__c ){
                        lineBudget = budget;
                        break;
                    }
                }
            }
            if(lineBudget == null){
                for (Budget__c budget : costCenterBudgets) {
                    if( lineBudgetYear == budget.Year__c &&  (Id)line.get('Entity__c') == budget.Entity__c && (Id)line.get('CostCenter__c') == budget.CostCenter__c ){
                        lineBudget = budget;
                        break;
                    }
                }
            }
            if(lineBudget == null){
                for (Budget__c budget : departementBudgets) {
                    if( lineBudgetYear == budget.Year__c && (Id)line.get('Entity__c') == budget.Entity__c && costCenters.get((Id)line.get('CostCenter__c')).Department__c  == budget.Department__c ){
                        lineBudget = budget;
                        break;
                    }
                }
            }

            if(lineBudget != null){ //Budget found

                if(lineBudget.RemainingCommittedAmount__c >= ttcAmountConverted){
                    line.put('Budget__c', lineBudget.Id);
                    line.put('TECH_BudgetFilled__c', true);

                    if(lineBudget.CommittedAmount__c == null){
                        
                        if(mapBudgetsToUpate.containsKey(lineBudget.Id)){
                            mapBudgetsToUpate.get(lineBudget.Id).CommittedAmount__c = ttcAmountConverted;
                        }else{
                            lineBudget.CommittedAmount__c = ttcAmountConverted;
                        }

                    }else{

                        if(mapBudgetsToUpate.containsKey(lineBudget.Id)){
                            mapBudgetsToUpate.get(lineBudget.Id).CommittedAmount__c += ttcAmountConverted;
                        }else{
                            lineBudget.CommittedAmount__c += ttcAmountConverted;
                        }
                    }

                    if(!mapBudgetsToUpate.containsKey(lineBudget.Id)){
                        mapBudgetsToUpate.put(lineBudget.Id, lineBudget);
                    }
                    

                }else{
                    if(sp != null) Database.rollback(sp);
                    line.addError(String.format(Label.SM018_NotEnoughLeftBudgettoBeEngaged, new List<String>{lineBudget.Name}));
                }
            }else{
                line.put('Budget__c', null);
                line.put('TECH_BudgetFilled__c', false);
            }
        }
        if(mapBudgetsToUpate.values().size() > 0){
            update mapBudgetsToUpate.values();
        }
        
    }

    public static void removeOldEngagedBudgets(Map<Id, SObject> mapLines){
        Map<Id, Decimal> mapBudgetAmount = new Map<Id, Decimal>();
        for(SObject line : mapLines.values()){
            if(line.get('Budget__c') != null){
                Decimal ttcAmount = (Decimal)line.get('HTAmount__c') + (Decimal)line.get('TECH_TVAAmount__c');
                Decimal ttcAmountConverted = SM020_ManageCurrencies.convertToUserCurrency( ttcAmount, (String)line.get('CurrencyIsoCode') );
                if(mapBudgetAmount.containsKey( (Id)line.get('Budget__c') )){
                    Decimal amount = mapBudgetAmount.get( (Id)line.get('Budget__c') ) + ttcAmountConverted;
                    mapBudgetAmount.put( (Id)line.get('Budget__c'), amount);
                }else{
                    mapBudgetAmount.put( (Id)line.get('Budget__c'), ttcAmountConverted);
                }
            }
        }
        if(mapBudgetAmount.keySet().size() > 0){
            List<Budget__c> listBudgets = EM017_Budget.getListByIds(mapBudgetAmount.keySet());
            for(Budget__c budget : listBudgets){
                budget.CommittedAmount__c -= mapBudgetAmount.get(budget.Id);
                System.debug('budget'+budget.CommittedAmount__c );
            }
            update listBudgets;
        }
    }

}