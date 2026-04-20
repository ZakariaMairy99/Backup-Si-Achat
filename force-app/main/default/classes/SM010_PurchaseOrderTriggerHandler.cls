/*
 * @File Name        :  SM010_PurchaseOrderTriggerHandler
 * @Description      :  Service manager 010 (Handler) for Purchase Order trigger.
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Class
 * @Modification Log :
 * 1.0       			  					D&A TECHNOLOGIES
 * -------------------------------------------------------------------------------------
 **/
public class SM010_PurchaseOrderTriggerHandler {
    private final static String CLASS_NAME = 'SM010_PurchaseOrderTriggerHandler';
    
    /**
     * @Description      :   global function for after update trigger of PurchaseOrder.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   newPO	=> new PurchaseOrder__c
     * 					:   oldMap	=> old PurchaseOrder__c
     * @Return           :   void
     * @Modification Log :
     * 1.0       			  					D&A TECHNOLOGIES
     * -------------------------------------------------------------------------------------
     **/
    public static void handleAfterUpdate(List<PurchaseOrder__c> newPO, Map<Id, PurchaseOrder__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'handleAfterUpdate', '[newPO] :' + newPO + ' [oldMap] :' + oldMap);
        Map<Id,PurchaseOrder__c> poToRemoveBudget = new Map<Id,PurchaseOrder__c>();
        List<PurchaseOrder__c> poToProcess=new List<PurchaseOrder__c>();
        Map<Id,PurchaseOrder__c> poToChangeLines = new Map<Id,PurchaseOrder__c>();
        for (PurchaseOrder__c po : newPO) {
            PurchaseOrder__c oldPO = oldMap.get(po.Id);
            if( ObjectUtils.isChanged(po, oldPO, EM002_PurchaseOrder.STATUS_FIELD_API_NAME)
               && po.Status__c == EM002_PurchaseOrder.STATUS_REJECTED ){
                poToRemoveBudget.put(po.Id, po);
            }
            
            // check if 'AuthorizedAmount' , 'Costcenter__c'  have been changed ,
            if( oldPO.RecordTypeId == EM002_PurchaseOrder.RT_MISE_A_DISPOSITION && 
            ( oldPO.CostCenter__c != po.CostCenter__c || oldPO.AuthorizedAmount__c != po.AuthorizedAmount__c ||
            oldPO.Entity__c != po.Entity__c || oldPO.PurchaseFamilyCode__c != po.PurchaseFamilyCode__c  )){
                poToProcess.add(po);               
            }
            
            //check if Entite or supplier has been changed in statut "en cours de creation"
            if( po.RecordTypeId == EM002_PurchaseOrder.RT_HORS_CATALOGUE && po.Status__c == EM002_PurchaseOrder.STATUS_BEING_CREATED && 
                ( oldPO.Supplier__c != po.Supplier__c || oldPO.Entity__c != po.Entity__c )
            ){
                poToChangeLines.put(po.Id,po);
            } 
        }


        if(poToRemoveBudget.keySet().size() > 0){
            decreaseEngagedBudget(poToRemoveBudget);
        }
        // if it's the case then update pl
        if(poToProcess.size() > 0 ){
            SM007_PurchasingLineTriggerHandler.UpdatePlWhenPOIsUpdated(poToProcess);
        }
        
        if( poToChangeLines.size() > 0 ){
            updatePlLinesInDAHorsCatalog(poToChangeLines);
        }

        PAD.debugLogEnd(CLASS_NAME, 'handleAfterUpdate', '');

    }
    
    /**
     * @Description      :   global function for before insert trigger of PurchaseOrder.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   newPO	=> new PurchaseOrder__c
     * @Return           :   void
     * @Modification Log :
     * 1.0       			  					D&A TECHNOLOGIES
     * -------------------------------------------------------------------------------------
     **/
    public static void handleBeforeInsert(List<PurchaseOrder__c> newPO){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforeInsert', '[newPO] :' + newPO);
        Map<Id,PurchaseOrder__c> poToAddSupplier = new Map<Id,PurchaseOrder__c>();
        
        for (PurchaseOrder__c po : newPO) {
            if( po.RecordTypeId == ObjectUtils.recordTypeIdByDevName(EM002_PurchaseOrder.SOBJECT_API_NAME, EM002_PurchaseOrder.MISE_A_DISPOSITION_RECORD_TYPE_DEV_NAME) && String.isNotEmpty(po.Entity__c)  ){
                poToAddSupplier.put(po.Id, po);
            }
        }
        if(poToAddSupplier.keySet().size() > 0){
            affectDefaultSupplier(poToAddSupplier);
        }
        PAD.debugLogEnd(CLASS_NAME, 'handleBeforeInsert', '');
    }
         
    /**
     * @Description      :   before update function for valid PurchaseOrder -> used Immo code .
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :  
     * @Return           :   void
     * @Modification Log :
     * 1.0       			 					AINANE Sara
     * -------------------------------------------------------------------------------------
     **/
    
    public static void handleBeforeUpdate(Map<Id, PurchaseOrder__c> newMap,  Map<Id, PurchaseOrder__c> oldMap){
        Set<Id> IdPL=new Set<Id>();
        Set<Id> Assetlist=new Set<Id>();
        Map<Id,PurchaseOrder__c> poToUpdateWithNewDefaultSupplier = new Map<Id,PurchaseOrder__c>();
        List<AssetCode__c> AssetCodeList=new List<AssetCode__c>();
        for (Id PurchaseOrderId : newMap.KeySet()) {
            PurchaseOrder__c oldPO = oldMap.get(PurchaseOrderId);
            PurchaseOrder__c newPO = newMap.get(PurchaseOrderId);
            if(oldPO.Status__c != newPO.Status__c && newPO.Status__c == EM002_PurchaseOrder.STATUS_VALIDEE){
                IdPL.add(PurchaseOrderId);
                
            }
            // debut 
            //  Affect default supplier before update 
            if( oldPO.RecordTypeId == EM002_PurchaseOrder.RT_MISE_A_DISPOSITION &&  oldPO.Entity__c != newPO.Entity__c  ){
                poToUpdateWithNewDefaultSupplier.put(oldPO.Id ,newPO );          
            }

            // fin
            for (PurchasingLine__c PLO :DM004_PurchasingLine.getListByPurchaseOrder(IdPL) ){
                if(PLO.AssetCode__r.statut__c==EM030_AssetCode.STATUS_VALID){
                    Assetlist.add(PLO.AssetCode__c);
                }
            } 
            for (AssetCode__c AssetCode :DM030_AssetCode.getListByIds(Assetlist) ){
                AssetCode.statut__c=EM030_AssetCode.STATUS_USED;
                AssetCodeList.add(AssetCode);
            }
            
            try {
                update AssetCodeList;
                
            } catch (Exception e ) {
                System.debug('erreur'+e.getMessage());
            }

            
        }
        // debut 

        if(  poToUpdateWithNewDefaultSupplier.keySet().size()> 0 ){
            System.debug(' calling affectDefaultSupplier');
            affectDefaultSupplier(poToUpdateWithNewDefaultSupplier);

        }
        // fin 
    }

   
    
    /**
     * @Description      :   Decrease engaged budget for rejected purchase orders.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   mapRejectedPO	=> map of rejected purchase orders
     * @Return           :   void
     * @Modification Log :
     * 1.0       			 					D&A TECHNOLOGIES
     * -------------------------------------------------------------------------------------
     **/
    public static void decreaseEngagedBudget(Map<Id,PurchaseOrder__c> mapRejectedPO){        
        Map<Id, PurchasingLine__c> purshasingLines = new Map<Id, PurchasingLine__c> ( EM004_PurchasingLine.getListPoId(mapRejectedPO.keySet()) );
        SM018_ManageBudgets.removeOldEngagedBudgets(purshasingLines);
    }
    
    public static void affectDefaultSupplier(Map<Id,PurchaseOrder__c> mapPO){
        
        Set<Id> entityIds = new Set<Id>();
        Set<String> entityCodes = new set<String>();
        List<FournisseurCaisseSettings__mdt> fournisseurCaisseSettings = new List<FournisseurCaisseSettings__mdt>();
        Map<String, FournisseurCaisseSettings__mdt> mapEntityCodeSupplierSetting = new Map<String, FournisseurCaisseSettings__mdt>();
        Map<Id, FournisseurCaisseSettings__mdt> mapEntityIdSupplierSetting = new Map<Id, FournisseurCaisseSettings__mdt>();
        
        for(PurchaseOrder__c po : mapPO.values()){
            entityIds.add(po.Entity__c);
        }
        System.debug('entityIds'+entityIds);
        
        List<Entity__c> entities = EM018_Entity.getListByIds(entityIds);
        for(Entity__c entity : entities){
            entityCodes.add(entity.EntityCode__c);
        }
        System.debug('entityCodes'+entityCodes);

        fournisseurCaisseSettings = EM029_FournisseurCaisseMdt.getListByEntityCode(entityCodes);
        System.debug('fournisseurCaisseSettings'+fournisseurCaisseSettings);

        for( FournisseurCaisseSettings__mdt setting  : fournisseurCaisseSettings ){
            mapEntityCodeSupplierSetting.put(setting.DeveloperName,setting);
        }
        System.debug('mapEntityCodeSupplierSetting'+mapEntityCodeSupplierSetting);

        for(Entity__c entity : entities){
            if(mapEntityCodeSupplierSetting.containsKey(entity.EntityCode__c)){
                mapEntityIdSupplierSetting.put(entity.Id, mapEntityCodeSupplierSetting.get(entity.EntityCode__c));
            }
        }
        System.debug('mapEntityIdSupplierSetting'+mapEntityIdSupplierSetting);

        if(mapEntityIdSupplierSetting.keySet().size() > 0){
            List<String> suppliersName = new List<String>();
            Map<String, Account> suppliersByName =  new map<String,Account>();
            for(PurchaseOrder__c po : mapPO.values()){
                System.debug('po.Entity__c : '+po.Entity__c);
                if(mapEntityIdSupplierSetting.containsKey(po.Entity__c)){
                    System.debug('mapEntityIdSupplierSetting.containsKey(po.Entity__c) : >> '+mapEntityIdSupplierSetting.get(po.Entity__c));
					FournisseurCaisseSettings__mdt supplierSettings = mapEntityIdSupplierSetting.get(po.Entity__c);
                	suppliersName.add(supplierSettings.SupplierName__c);  
                    System.debug('211 errror');                  
                }else{
                    System.debug('Label.AddInvoicesController_NoSettingsForSupplierCaisse');
                    po.addError(Label.AddInvoicesController_NoSettingsForSupplierCaisse);
                }
            }
            System.debug('suppliersName'+suppliersName);
            List<Account> fournisseurs = EM001_Account.getListByNames(suppliersName);
            System.debug('fournisseurs'+fournisseurs);
            for(Account supplier : fournisseurs){
                suppliersByName.put(supplier.Name, supplier);
            }
            System.debug('suppliersByName'+suppliersByName);
            for(PurchaseOrder__c po : mapPO.values()){
                if(mapEntityIdSupplierSetting.containsKey(po.Entity__c) && suppliersByName.containsKey( mapEntityIdSupplierSetting.get(po.Entity__c).SupplierName__c ) ){
                    System.debug('suppliersByName.get( mapEntityIdSupplierSetting.get(po.Entity__c).SupplierName__c ).Id'+suppliersByName.get( mapEntityIdSupplierSetting.get(po.Entity__c).SupplierName__c ).Id);
                    po.Supplier__c = suppliersByName.get( mapEntityIdSupplierSetting.get(po.Entity__c).SupplierName__c ).Id;
                }else{
                   po.addError(Label.AddInvoicesController_NoSupplierFoundForCaisseInvoice + ' ' + mapEntityIdSupplierSetting.get(po.Entity__c).MasterLabel); 
                }
            }
            System.debug('mapPO.values()'+mapPO.values()[0].Supplier__c);
        }
    }
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description handleAfterInsert
     */
    public static void handleAfterInsert(List<PurchaseOrder__c> newPO){
    
    // START CHANGE: Check the Bypass Flag -----------------------
    // If the Clone process is running, STOP here. Do not create default lines.
    if (PAD.bypassInsertLinePermission == true) {
        return; 
    }
    // END CHANGE ------------------------------------------------

    Map<Id , PurchaseOrder__c> poMapToProcess =  new Map<Id , PurchaseOrder__c>();
    List<PurchasingLine__c> plToInsert =  new List<PurchasingLine__c>();
    
    for(PurchaseOrder__c  po : newPO){
        if(po.RecordTypeId == EM002_PurchaseOrder.RT_MISE_A_DISPOSITION)
        {   
            PurchasingLine__c pl = new PurchasingLine__c( 
                RecordTypeId =  EM004_PurchasingLine.RT_MISE_DISPOSITION , 
                ProductName__c = po.ProductLabel__c ,
                CostCenter__c = po.CostCenter__c,
                PurchaseOrder__c = po.Id ,
                Entity__c = po.Entity__c ,
                UnitPriceHT__c = po.AuthorizedAmount__c,
                Supplier__c = po.Supplier__c ,  
                PurchaseFamilyCode__c = po.PurchaseFamilyCode__c 
            );
            plToInsert.add(pl);
        }
    }

    if(plToInsert.size() > 0){
        insert plToInsert;
    } 
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description rendre commentaire du  rejet d'une DA de type 'Demande d'achat', obligatoire
     * @src : http://christopheralunlewis.blogspot.com/2012/09/making-rejection-comments-mandatory-in.html 
     */
    public static void MakeCommentMandantoryBeforeFinalReject(List<PurchaseOrder__c> newPO ,   Map<Id, PurchaseOrder__c> oldMap){
        Map<Id, PurchaseOrder__c> rejectedStatements = new Map<Id, PurchaseOrder__c>{};
        List<PurchaseOrder__c> PurchaseOrderListToUpdate = new  List<PurchaseOrder__c>();
        for(PurchaseOrder__c inv: newPO)
        {
        /* 
            Get the old object record, and check if the approval status 
            field has been updated to rejected. If so, put it in a map 
            so we only have to use 1 SOQL query to do all checks.
        */
        PurchaseOrder__c oldInv = oldMap.get(inv.Id);

        if (oldInv.Status__c != EM002_PurchaseOrder.STATUS_DA_REJECTED
            && inv.Status__c == EM002_PurchaseOrder.STATUS_DA_REJECTED)
        { 
            rejectedStatements.put(inv.Id, inv);  
        }
        }

        if (!rejectedStatements.isEmpty())  
        {
        // Get the most recent approval process instance for the object.
        // If there are some approvals to be reviewed for approval, then
        // get the most recent process instance for each object.
        Set<Id> processInstanceIds = new Set<Id>{};

        for (PurchaseOrder__c invs : EM002_PurchaseOrder.getListWithProcessInstanceId(rejectedStatements))
        {
            processInstanceIds.add(invs.ProcessInstances[0].Id);
        }
            
        // Now that we have the most recent process instances, we can check
        // the most recent process steps for comments.  
        for (ProcessInstance pi : EM039_ProcessInstance.getApprovalStepsByProcessInstanceId(processInstanceIds))   
        {                   
            if ((pi.Steps[0].Comments == null || pi.Steps[0].Comments.trim().length() == 0))
            {
            rejectedStatements.get(pi.TargetObjectId).addError(Label.SM010_RequiredRejectComment);
            }else{
            PurchaseOrder__c po = rejectedStatements.get(pi.TargetObjectId);
            po.CommentsFullPR__c = po.CommentsFullPR__c + '\n\n <ul> <li> Commentaire de refus d\'approbation : '+pi.Steps[0].Comments.trim()+'</li></ul>';
            }
        }  
        }
    }


    /**
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   newMap	=> new PurchaseOrder__c
     * 					:    oldMap	=> old PurchaseOrder__c
     * @Description      :   Function for after update trigger of PurchaseOrder.
     *                       Si le code immo est changé au niveau de la "DA avec catalogue" , on change automatiquement les codes immo des lignes d'achats(de type asset) associees a cette DA 
     * @Return           :   void
     * -------------------------------------------------------------------------------------
     **/
    public static void updateCodeImmoInPoWithCatalogLines(Map<Id, PurchaseOrder__c> newMap, Map<Id, PurchaseOrder__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'updateCodeImmoInPoWithCatalogLines', '[newMap] :' + newMap + ' [oldMap] :' + oldMap);
        Set<Id> poIds = new Set<Id>();
        List<PurchasingLine__c> poLinesToUpdate = new List<PurchasingLine__c>();
        Id RT_PoAvecCatalogueId = EM002_PurchaseOrder.RT_WITH_CATALOGUE;
        for (PurchaseOrder__c po : newMap.values()) {
            PurchaseOrder__c oldPo = oldMap.get(po.Id);
            if( po.Status__c == EM002_PurchaseOrder.STATUS_BEING_CREATED && po.RecordTypeId == RT_PoAvecCatalogueId
               && po.AssetCode__c != oldPo.AssetCode__c){
                poIds.add(po.Id);
            }
        }

        if(poIds.size() > 0 ){
            Map<Id,List<PurchasingLine__c>> mapListPoLinesByPoId = EM004_PurchasingLine.getMapLinesByPoIds(poIds);
            for(Id poId : poIds){
                if(mapListPoLinesByPoId.get(poId) != null){
                    PurchaseOrder__c newPo = newMap.get(poId);
                    for(PurchasingLine__c poLine : mapListPoLinesByPoId.get(poId)){
                        if(poLine.ProductType__c == EM004_PurchasingLine.TYPE_PRODUCT_ASSET){
                            poLine.AssetCode__c = newPo.AssetCode__c;
                            poLinesToUpdate.add(poLine);
                        }
                    }
                }
            }

            if(poLinesToUpdate.size() > 0){
                update poLinesToUpdate;
            }
        }

        PAD.debugLogEnd(CLASS_NAME, 'updateCodeImmoInPoWithCatalogLines', '');
    }
    
    /**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description - remplir le champ Country__c au niveau du contrat par le pays de l'entite choisi
	 */
    public static void FillInDACountry(List<PurchaseOrder__c> newPO){

        List<PurchaseOrder__c> listPO = new List<PurchaseOrder__c>();
        for(PurchaseOrder__c po : newPO){
            if(po.Entity__c != null){
                listPO.add(po);
            }
        }

        Map<Id , Entity__c> EntityWithPoIdMap = EM018_Entity.getMapEntityWithPOId(listPO);    
        for (PurchaseOrder__c po : newPO) {
            if( EntityWithPoIdMap.get(po.Id) != null ){
                po.Pays__c=EntityWithPoIdMap.get(po.Id).Pays__c;
            }
        }        
    }


    /**
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Description      :   Function for after update trigger of PurchaseOrder.
     *                       Si l'entite ou bien le fournsseur est changé au niveau de la "DA hors catalogue" , on change automatiquement les memes infos dans les lignes d'achats associees a cette DA 
     * @Return           :   void
     * -------------------------------------------------------------------------------------
     **/
    public static void updatePlLinesInDAHorsCatalog( Map<Id,PurchaseOrder__c> poToChangeLines ){ 
        PAD.debugLogBegin(CLASS_NAME, 'updatePlLinesInDAHorsCatalog', '[poToChangeLines] :' + poToChangeLines );

        if( poToChangeLines != null && poToChangeLines.size() > 0 ){
            Map<Id,List<PurchasingLine__c>> mapListPoLinesByPoId = EM004_PurchasingLine.getMapLinesByPoIds(poToChangeLines.keySet());
            List<PurchasingLine__c> poLinesToUpdate = new List<PurchasingLine__c>();
    
            for (PurchaseOrder__c po : poToChangeLines.values()) {
                if(mapListPoLinesByPoId.get(po.Id) != null){
                    for(PurchasingLine__c plLine : mapListPoLinesByPoId.get(po.Id)){
                        plLine.Supplier__c = po.Supplier__c;
                        plLine.Entity__c = po.Entity__c;
                        poLinesToUpdate.add(plLine);
                    }
                }
            }
    
            if(poLinesToUpdate.size() > 0){
                update poLinesToUpdate;
            }
        }

        PAD.debugLogEnd(CLASS_NAME, 'updatePlLinesInDAHorsCatalog', '');
    }
}