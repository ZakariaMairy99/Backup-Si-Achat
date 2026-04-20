/**
* @File Name        :  SM009_ContractLineTriggerHandler
* @Description      :  Service manager 009 (Handler) for Contract line trigger.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
public with sharing class SM009_ContractLineTriggerHandler {
    private final static String CLASS_NAME = 'SM009_ContractLineTriggerHandler';
    
	/**
    * @Description      :   global function for before insert trigger of contractLines.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   newCL	=> new ContractLine__c
    * @Return           :   void
    * @Modification Log :
    * 1.0       			2020-08-03  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleBeforeInsert(List<ContractLine__c> newContractLines){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforeInsert', '[newContractLines] :' + newContractLines);
        List<ContractLine__c> clToAddBudget = new List<ContractLine__c>();
        Map<ContractLine__c, Id> mapCLAssetCode = new Map<ContractLine__c, Id>();

        for (ContractLine__c contractLine : newContractLines) {
            if(!ObjectUtils.IsEmpty((String)contractLine.PurchaseFamilyCode__c) && !ObjectUtils.IsEmpty((String)contractLine.CostCenter__c) ){
                clToAddBudget.add(contractLine);
            }
            if(!String.isEmpty(contractLine.AssetNumber__c)){
                mapCLAssetCode.put(contractLine, contractLine.AssetNumber__c);
            }
        }

        if(mapCLAssetCode.keySet().size() > 0){
            checkAssetCodeValidity(mapCLAssetCode);
        }

        if(clToAddBudget.size() > 0){

            SM018_ManageBudgets.updateLinesWithBudget(clToAddBudget, null);
        }
        PAD.debugLogEnd(CLASS_NAME, 'handleBeforeInsert', '');
    }
    
    /**
    * @Description      :   global function for before update trigger of contractLines.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   newCL	=> new ContractLine
    * 					:   oldMap	=> old Map ContractLine
    * @Return           :   void
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleBeforeUpdate(list<ContractLine__c> newCL, Map<Id, ContractLine__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforeUpdate', '[newCL] :' + newCL + ' [oldMap] :' + oldMap);
        List<ContractLine__c> clToUpdateBudget = new List<ContractLine__c>();
        Map<Id,ContractLine__c> mapCLOldBudget = new Map<Id,ContractLine__c>();
        Map<ContractLine__c, Id> mapCLAssetCode = new Map<ContractLine__c, Id>();

        for (ContractLine__c contractLine : newCL) {
            ContractLine__c oldCL = oldMap.get(contractLine.Id);
            if(!ObjectUtils.IsEmpty((String)contractLine.PurchaseFamilyCode__c) && !ObjectUtils.IsEmpty((String)contractLine.CostCenter__c) && 
                ( ObjectUtils.isChanged(contractLine, oldCL, 'CostCenter__c') || ObjectUtils.isChanged(contractLine, oldCL, 'PurchaseFamilyCode__c') || ObjectUtils.isChanged(contractLine, oldCL, 'HTAmount__c') || ObjectUtils.isChanged(contractLine, oldCL, 'TTCAmount__c') || ObjectUtils.isChanged(contractLine, oldCL, 'TVACode__c') ) ){
                if( !ObjectUtils.IsEmpty((String)contractLine.Budget__c) ){
                    mapCLOldBudget.put(oldCL.Id, oldCL);
                }
                clToUpdateBudget.add(contractLine);
            }
            if(!String.isEmpty(contractLine.AssetNumber__c) &&  ObjectUtils.isChanged(contractLine, oldCL, 'AssetNumber__c')){
                mapCLAssetCode.put(contractLine, contractLine.AssetNumber__c);
            }
        }

        if(mapCLAssetCode.keySet().size() > 0){
            checkAssetCodeValidity(mapCLAssetCode);
        }

        if(clToUpdateBudget.size() > 0){
            Savepoint sp = Database.setSavepoint();
            if(mapCLOldBudget.keySet().size() > 0){
                SM018_ManageBudgets.removeOldEngagedBudgets(mapCLOldBudget);
            }
            SM018_ManageBudgets.updateLinesWithBudget(clToUpdateBudget, sp);
        }
        PAD.debugLogEnd(CLASS_NAME, 'handleBeforeInsert', '');
        
    }
    
    /**
    * @Description      :   global function for before delete trigger of ContractLines.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   oldCL	=> deleted ContractLines
    * @Return           :   
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleBeforeDelete(Map<Id,ContractLine__c> oldCL){
        SM018_ManageBudgets.removeOldEngagedBudgets(oldCL);
    }
    
    public static void checkAssetCodeValidity(Map<ContractLine__c, Id> mapPLAssetCode){
        Set<Id> assetCodesIds = new Set<Id>();
        for(Id assetCodeId : mapPLAssetCode.values()){
            assetCodesIds.add(assetCodeId);
        }
        Map<Id,AssetCode__c> assetCodes = new Map<Id, AssetCode__c>( EM030_AssetCode.getListByIds(assetCodesIds) );
        
        for(ContractLine__c cl : mapPLAssetCode.keySet()){
            AssetCode__c assetCode = assetCodes.get(cl.AssetNumber__c);
            if(assetCode.Statut__c == EM030_AssetCode.STATUS_VALID || assetCode.Statut__c == EM030_AssetCode.STATUS_USED){
                cl.TECH_AssetCodeFilledAndApproved__c = true;
            }else{
                cl.TECH_AssetCodeFilledAndApproved__c = false;
            }
        }
    }
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description calculet montant HT pour ligne de contrat de type 'conditions tarrifaires'
     */
    public static void UpdatePricingConditionsCLHTAmount(List<ContractLine__c> newContractLines){
        for (ContractLine__c contractLine : newContractLines) {
            if(contractLine.RecordTypeId == EM009_ContractLine.PRICINGCONDITIONS_RECORDTYPE_ID &&  contractLine.UnitPriceHT__c != null &&
                        contractLine.Quantity__c != null  ) {
                contractLine.HTAmount__c = contractLine.UnitPriceHT__c *  contractLine.Quantity__c ;
            }
        }

    }
}