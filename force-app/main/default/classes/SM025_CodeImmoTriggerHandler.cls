/**
* @Description      :   Code d'immobilisation Trigger handler .
* @Author           :   D&A TECHNOLOGIES
* @date             :   
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class SM025_CodeImmoTriggerHandler {
    private final static String CLASS_NAME = 'SM0025_CodeImmoTriggerHandler';
    
    /**
* @Description      :   Update Asset_Code informations after validation of code.
* @Author           :   D&A TECHNOLOGIES
* @date             :   
* @Return           :   void
* @Modification Log :
* 1.0       			  					 D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
    public static void CodeImmoBeforeUpdateTriggerHandler(List<AssetCode__c> listAsset, Map<Id, AssetCode__c> oldMap) {
        for(AssetCode__c asset : listAsset) {
            AssetCode__c oldAssetCode = oldMap.get(asset.Id);
          
            if( ObjectUtils.isChanged(asset, oldAssetCode, 'immoCode__c' ) && asset.immoCode__c !=null && asset.statut__c!=EM030_AssetCode.STATUS_USED)
            {  
                asset.put('statut__c',EM030_AssetCode.STATUS_VALID); 
                String nameCodeImmo = asset.Name;
                String descriptionImmo = asset.description__c;
                if(descriptionImmo!=null)
                {   
                    asset.description__c =String.format(Label.SM025_AssetCode_Description, new List<String>{nameCodeImmo})+ '  / '+ descriptionImmo;
                }
                else {
                    
                    asset.description__c =String.format(Label.SM025_AssetCode_Description,new List<String> {nameCodeImmo});
                }
                String codeImmo = asset.immoCode__c;
                asset.name = codeImmo;
            }
        }
    }
    
    /**
* @Description      :   global function for before insert trigger of AssetCode.
* @Author           :   D&A TECHNOLOGIES
* @date             :   
* @Param            :   
* @Return           :   void
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/   
    public static void  createTask(List<AssetCode__c> listAsset){ 
        List<Task> taskList = new List<Task>();
        
        for(AssetCode__c asset : listAsset) {
            Task tsk = new Task();
            tsk.Subject =Label.SM025_CodeImmobilisationTriggerHandlerSubject;
            tsk.Description =Label.SM025_CodeImmobilisationTriggerHandlerDescription ;
            tsk.Status = 'Open';
            tsk.Priority = 'Normal';
            tsk.OwnerId=asset.AssetCodeValidator__c;
            tsk.WhatId = asset.Id;
            taskList.add(tsk);
        }
        system.debug('test notif doha');
        Database.DMLOptions dlo = new Database.DMLOptions();
        dlo.EmailHeader.triggerUserEmail = true;    
        Database.insert(taskList,dlo);
        system.debug('test notif sara');
    }
    
    /**
* @Description      :   global function for after update trigger of AssetCode.
* @Author           :   D&A TECHNOLOGIES
* @date             :   2020-08-04
* @Param            :   newInvoices	=> new AssetCodes
* 					:   oldMap	=> old AssetCodes
* @Return           :   void
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
    public static void handleAfterUpdate(List<AssetCode__c> newAssetCodes, Map<Id, AssetCode__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'handleAfterUpdate', '[newAssetCodes] :' + newAssetCodes + ' [oldMap] :' + oldMap);
        Set<Id> validatedAssetCodesIds = new Set<Id>();
        
        for (AssetCode__c assetCode : newAssetCodes) {
            AssetCode__c oldAssetCode = oldMap.get(assetCode.Id);
            if( ObjectUtils.isChanged(assetCode, oldAssetCode, 'statut__c' ) && assetCode.statut__c == EM030_AssetCode.STATUS_VALID ){
                validatedAssetCodesIds.add(assetCode.Id);
            }
        }
        
        if(validatedAssetCodesIds.size() > 0){
            updateLinesAssetCodeFilledAndApproved(validatedAssetCodesIds);
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'handleAfterUpdate', '');
    }


    
    public static void handleAfterInsert(List<AssetCode__c> newAssetCodes){
        PAD.debugLogBegin(CLASS_NAME, 'handleAfterInsert', '[newAssetCodes] :' + newAssetCodes);
        List<AssetCode__c> listAsset = new List<AssetCode__c>();
        
        for (AssetCode__c assetCode : newAssetCodes) {
            if(assetCode.statut__c == EM030_AssetCode.STATUS_EN_COURS){
                listAsset.add(assetCode);
            }
        }
        
        if(listAsset.size() > 0){
            createTask(listAsset);
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'handleAfterInsert', '');
    }
    /**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description - remplir le champ Country__c au niveau du code Immo par le pays de l'entite choisi
	 */
    public static void FillInAssetCodeCountry(List<AssetCode__c> newAssetCodes){
        
        List<AssetCode__c> listAsset = new List<AssetCode__c>();
        for(AssetCode__c code : newAssetCodes){
            if(code.Entity__c != null){
                listAsset.add(code);
            }
        }
        if(listAsset.size()>0){
            Map<Id , Entity__c> EntityWithAssetCodeIdMap = EM018_Entity.getMapEntityWithAssetCodeId(listAsset);   
            for (AssetCode__c assetCode : newAssetCodes) {
                if(EntityWithAssetCodeIdMap.get(assetCode.Id) != null){
                    assetCode.Country__c=EntityWithAssetCodeIdMap.get(assetCode.Id).Pays__c;
                }
            }
        }   
    }

    
    
    /**
* @Description      :   update tech field AssetCodeFilledAndApproved__c in lines related to AssetCode
* @Author           :   D&A TECHNOLOGIES
* @date             :   
* @Param            :   validatedAssetCodesIds	=> set of validated asset codes
* @Return           :   void
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
    public static void updateLinesAssetCodeFilledAndApproved(Set<Id> validatedAssetCodesIds){
        PAD.debugLogBegin(CLASS_NAME, 'updateLinesAssetCodeFilledAndApproved', '[validatedAssetCodesIds] :' + validatedAssetCodesIds);
        
        List<PurchasingLine__c> listPL = EM004_PurchasingLine.getListByAssetCodeIds(validatedAssetCodesIds);
        List<ContractLine__c> listCL = EM009_ContractLine.getListByAssetCodeIds(validatedAssetCodesIds);
        List<SObject> listSobject = new List<SObject>();
        
        for(PurchasingLine__c pl : listPL){
            pl.TECH_AssetCodeFilledAndApproved__c = true;
        }
        
        for(ContractLine__c cl : listCL){
            cl.TECH_AssetCodeFilledAndApproved__c = true;
        }
        
        if(listPL.size() > 0){
            listSobject.addAll(listPL);
        }
        if(listCL.size() > 0){
            listSobject.addAll(listCL);
        }
        
        if(listSobject.size() > 0){
            ObjectUtils.updateByPassingValidation(listSobject);
        }
        
        
        PAD.debugLogEnd(CLASS_NAME, 'updateLinesAssetCodeFilledAndApproved', '');        
    }
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @description - Used to replace a validation rule : it's used to make sure that a assetCode cannot be updated if its status is 'Validé' or 'Utilisé'
************** ** Except for 'statut__c' and 'InvoicedQuantity__c' fields
* @param   newAssetCodes ==>  new AssetCode
********** oldMap       ===>  oldMap
* @return  RecordType
*/
    public static void validateAssetCodeUpdateAfterValidateOrUsedStatus(List<AssetCode__c> newAssetCodes, Map<Id, AssetCode__c> oldMap){
        Integer ErrorNumber = 0;
        for( AssetCode__c codeImmo : newAssetCodes ){
            if( oldMap.get(codeImmo.Id).statut__c == EM030_AssetCode.STATUS_USED || oldMap.get(codeImmo.Id).statut__c == EM030_AssetCode.STATUS_VALID ){
                
                Map<String,String>  changedField = ObjectUtils.getChangedFieldsApiNames( EM030_AssetCode.SOBJECT_API_NAME, codeImmo, oldMap.get(codeImmo.Id));
                if(  changedField.size() > 0 && (!(changedField.size() == 2 && ( changedField.keySet().contains('InvoicedQuantity__c') && changedField.keySet().contains('statut__c'))
                                                   || (changedField.size() == 1 &&  changedField.keySet().contains('InvoicedQuantity__c') ) 
                                                   || (changedField.size() == 1 &&  changedField.keySet().contains('statut__c') ) ))){
                                                       ErrorNumber++;
                                                   }
            }
        }
        if(ErrorNumber > 0 ){
            newAssetCodes[0].addError(Label.SM025_validateAssetCodeUpdate);
            
        }
    }
}