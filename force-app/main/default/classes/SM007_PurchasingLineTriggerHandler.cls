/**
* @File Name        :  SM007_PurchasingLineTriggerHandler
* @Description      :  Service manager 007 (Handler) for PurchasingLine trigger.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class SM007_PurchasingLineTriggerHandler {
    private final static String CLASS_NAME = 'SM007_PurchasingLineTriggerHandler';
    
    /**
    * @Description      :   global function for before insert trigger of purshachingLine.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   newPL	=> new PurchasingLines
    * @Return           :   void
    * @Modification Log :
    * 1.0       			 					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleBeforeInsert(list<PurchasingLine__c> newPL){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforeInsert', '[newPL] :' + newPL);
        List<PurchasingLine__c> plToAddBudget = new List<PurchasingLine__c>();
        Map<PurchasingLine__c, Id> mapPLAssetCode = new Map<PurchasingLine__c, Id>();
        
        for (PurchasingLine__c purshasingLine : newPL) {
            //aniss -- remplir TECH_AssetNotDone par "true" si (ProductType__c=='Asset' && AssetCode__c == null) ,sinon par "false"
            if(purshasingLine.ProductType__c == EM004_PurchasingLine.TYPE_PRODUCT_ASSET && String.isEmpty(purshasingLine.AssetCode__c) ){
                purshasingLine.TECH_AssetNotDone__c = true; 
            }else{
                purshasingLine.TECH_AssetNotDone__c = false;
            }
            //aniss -- end
            
            //if(!ObjectUtils.IsEmpty((String)purshasingLine.PurchaseFamilyCode__c) && !ObjectUtils.IsEmpty((String)purshasingLine.CostCenter__c) ){
            if( !ObjectUtils.IsEmpty((String)purshasingLine.CostCenter__c) ){
                plToAddBudget.add(purshasingLine);
            }
            if(!String.isEmpty(purshasingLine.AssetCode__c)){
                mapPLAssetCode.put(purshasingLine, purshasingLine.AssetCode__c);
            }
        }
        
        if(mapPLAssetCode.keySet().size() > 0){
            checkAssetCodeValidity(mapPLAssetCode);
        }
        
        if(plToAddBudget.size() > 0){
            SM018_ManageBudgets.updateLinesWithBudget(plToAddBudget, null);
        }
        PAD.debugLogEnd(CLASS_NAME, 'handleBeforeInsert', '');
    }
    
    /**
    * @Description      :   global function for before update trigger of purshachingLine.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   newPL	=> new PurchasingLines
    * 					:   oldMap	=> old Map PurchasingLines
    * @Return           :   void
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleBeforeUpdate(list<PurchasingLine__c> newPL, Map<Id, PurchasingLine__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforeUpdate', '[newPL] :' + newPL + ' [oldMap] :' + oldMap);
        List<PurchasingLine__c> plToUpdateBudget = new List<PurchasingLine__c>();
        Map<Id,PurchasingLine__c> mapPLOldBudget = new Map<Id,PurchasingLine__c>();
        Map<PurchasingLine__c, Id> mapPLAssetCode = new Map<PurchasingLine__c, Id>();
        
        for (PurchasingLine__c purshasingLine : newPL) {
            PurchasingLine__c oldPL = oldMap.get(purshasingLine.Id);

            //aniss -- remplir TECH_AssetNotDone par "true" si (ProductType__c=='Asset' && AssetCode__c == null) ,sinon par "false"
            if(purshasingLine.ProductType__c == EM004_PurchasingLine.TYPE_PRODUCT_ASSET && String.isEmpty(purshasingLine.AssetCode__c) ){
                purshasingLine.TECH_AssetNotDone__c = true; 
            }else{
                purshasingLine.TECH_AssetNotDone__c = false;
            }
            //aniss -- end

            //if(!ObjectUtils.IsEmpty((String)purshasingLine.PurchaseFamilyCode__c) && !ObjectUtils.IsEmpty((String)purshasingLine.CostCenter__c) &&
            if( !ObjectUtils.IsEmpty((String)purshasingLine.CostCenter__c) &&
               ( ObjectUtils.isChanged(purshasingLine, oldPL, 'CostCenter__c') || ObjectUtils.isChanged(purshasingLine, oldPL, 'PurchaseFamilyCode__c') || ObjectUtils.isChanged(purshasingLine, oldPL, 'UnitPriceHT__c') || ObjectUtils.isChanged(purshasingLine, oldPL, 'Quantity__c') || ObjectUtils.isChanged(purshasingLine, oldPL, 'TVACode__c') ) ){
                   if( !ObjectUtils.IsEmpty((String)purshasingLine.Budget__c) ){
                       mapPLOldBudget.put(oldPL.Id, oldPL);
                   }
                   plToUpdateBudget.add(purshasingLine);
               }
            if(!String.isEmpty(purshasingLine.AssetCode__c) &&  ObjectUtils.isChanged(purshasingLine, oldPL, 'AssetCode__c')){
                mapPLAssetCode.put(purshasingLine, purshasingLine.AssetCode__c);
            }
            
        }
        
        if(mapPLAssetCode.keySet().size() > 0){
            checkAssetCodeValidity(mapPLAssetCode);
        }
        
        if(plToUpdateBudget.size() > 0){
            Savepoint sp = Database.setSavepoint();
            if(mapPLOldBudget.keySet().size() > 0){
                SM018_ManageBudgets.removeOldEngagedBudgets(mapPLOldBudget);
            }
            SM018_ManageBudgets.updateLinesWithBudget(plToUpdateBudget, sp);
        }
        PAD.debugLogEnd(CLASS_NAME, 'handleBeforeInsert', '');
    }
    
    /**
    * @Description      :   global function for before delete trigger of purshachingLine.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   oldPL	=> deleted PurchasingLines
    * @Return           :   
    * @Modification Log :
    * 1.0       			 					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleBeforeDelete(Map<Id,PurchasingLine__c> oldPL){
        SM018_ManageBudgets.removeOldEngagedBudgets(oldPL);
    }

    
    public static void checkAssetCodeValidity(Map<PurchasingLine__c, Id> mapPLAssetCode){
        Set<Id> assetCodesIds = new Set<Id>();
        for(Id assetCodeId : mapPLAssetCode.values()){
            assetCodesIds.add(assetCodeId);
        }
        Map<Id,AssetCode__c> assetCodes = new Map<Id, AssetCode__c>( EM030_AssetCode.getListByIds(assetCodesIds) );
        
        for(PurchasingLine__c pl : mapPLAssetCode.keySet()){
            AssetCode__c assetCode = assetCodes.get(pl.AssetCode__c);
            if(assetCode.Statut__c == EM030_AssetCode.STATUS_VALID || assetCode.Statut__c == EM030_AssetCode.STATUS_USED){
                pl.TECH_AssetCodeFilledAndApproved__c = true;
            }else{
                pl.TECH_AssetCodeFilledAndApproved__c = false;
            }
        }
    }
       /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description Update pl when PurchaseOrder is  'DemandeMiseDisposition' 
     */
    public static void UpdatePlWhenPOIsUpdated(List<PurchaseOrder__c> newPO){
        Map<Id , PurchaseOrder__c> poMapToProcess =  new Map<Id , PurchaseOrder__c>();
        Set<Id> plId = new Set<Id>();
        List<PurchasingLine__c> plList = new List<PurchasingLine__c>();
        
        for(PurchaseOrder__c po : newPO){
            poMapToProcess.put( po.Id , po );
        }
        plList = EM004_PurchasingLine.getListPoId(poMapToProcess.KeySet());
        if(plList.size() > 0){
           for(PurchasingLine__c pl : plList ){

                    pl.CostCenter__c = poMapToProcess.get(pl.PurchaseOrder__c).CostCenter__c;
                    pl.UnitPriceHT__c = poMapToProcess.get(pl.PurchaseOrder__c).AuthorizedAmount__c;
                    pl.Entity__c = poMapToProcess.get(pl.PurchaseOrder__c).Entity__c;
                    pl.Supplier__c = poMapToProcess.get(pl.PurchaseOrder__c).Supplier__c;
                    pl.PurchaseFamilyCode__c = poMapToProcess.get(pl.PurchaseOrder__c).PurchaseFamilyCode__c;

                    System.debug(' sm007 Entity__c' +poMapToProcess.get(pl.PurchaseOrder__c).Entity__c);
                    System.debug(' sm007 Supplier' +poMapToProcess.get(pl.PurchaseOrder__c).Supplier__c);

           } 
           ObjectUtils.updateByPassingValidation(plList);

        }
        
    }
}