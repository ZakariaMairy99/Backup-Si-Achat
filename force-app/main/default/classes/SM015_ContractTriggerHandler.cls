/**
* @File Name        :  SM015_ContractTriggerHandler
* @Description      :  Service manager 015 (Handler) for Contact trigger.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
public class SM015_ContractTriggerHandler {
    private final static String CLASS_NAME = 'SM015_ContractTriggerHandler';
    
    /**
    * @Description      :   global function for after update trigger of Contract.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   newPL	=> new Contracts
    * 					:   oldMap	=> old Contracts
    * @Return           :   void
    * @Modification Log :
    * 1.0       			 					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleAfterUpdate(List<Contract__c> newContract, Map<Id, Contract__c> oldMap){        
        PAD.debugLogBegin(CLASS_NAME, 'handleAfterUpdate', '[newContract] :' + newContract + ' [oldMap] :' + oldMap);
        Map<Id,Contract__c> contractToRemoveBudget = new Map<Id,Contract__c>();
        
        for (Contract__c contract : newContract) {
            Contract__c oldContract = oldMap.get(contract.Id);
            if( ObjectUtils.isChanged(contract, oldContract, EM008_Contract.STATUS_FIELD_API_NAME)
               && contract.Status__c == EM008_Contract.APPROAVAL_STATUS_REJECTED ){
                   contractToRemoveBudget.put(contract.Id, contract);
               }
        }
        if(contractToRemoveBudget.keySet().size() > 0){
            decreaseEngagedBudget(contractToRemoveBudget);
        }
        PAD.debugLogEnd(CLASS_NAME, 'handleAfterUpdate', '');
    }
    
    /**
    * @Description      :   Decrease engaged budget for rejected contracts.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   mapRejectedContracts	=> map of rejected contracts
    * @Return           :   void
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void decreaseEngagedBudget(Map<Id,Contract__c> mapRejectedContracts){
        Map<Id, ContractLine__c> contractLines = new Map<Id, ContractLine__c> ( EM009_ContractLine.getListByContractIds(mapRejectedContracts.keySet()) );
        SM018_ManageBudgets.removeOldEngagedBudgets(contractLines);
    }
    /**
    * @Description      : Before  update function for valid contract -> used Immo code valid .
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :  
    * @Return           :   void
    * @Modification Log :
    * 1.0       			  					AINANE Sara
    * -------------------------------------------------------------------------------------
    **/
    
    public static void handleBeforeUpdate(Map<Id, Contract__c> newMap,  Map<Id, Contract__c> oldMap){
        Set<Id> IdPL=new Set<Id>();
        Set<Id> Assetlist=new Set<Id>();
        List<AssetCode__c> AssetCodeList=new List<AssetCode__c>();
        for (Id ContractIds : newMap.KeySet()) {
            Contract__c oldPO = oldMap.get(ContractIds);
            Contract__c newPO = newMap.get(ContractIds);
            if(oldPO.Status__c != newPO.Status__c && newPO.Status__c==EM008_Contract.APPROAVAL_STATUS_APPROVED){
                IdPL.add(ContractIds);
                
            }
            //check if contract has beem closed
            if(oldPO.CloseContract__c  != newPO.CloseContract__c  && newPO.CloseContract__c == true ){
                newPO.TECH_IsClosed__c = true ;                
            }
            
            for (ContractLine__c PLO :DM008_Contract.getListByContract(IdPL) ){
                if(PLO.AssetNumber__r.statut__c==EM030_AssetCode.STATUS_VALID){
                    Assetlist.add(PLO.AssetNumber__c);
                    
                }
            }
            for (AssetCode__c AssetCode :DM030_AssetCode.getListByIds(Assetlist) ){
                AssetCode.statut__c=EM030_AssetCode.STATUS_USED;
                AssetCodeList.add(AssetCode);
               
            }
            
            try {
                update AssetCodeList;
                
            } catch (Exception e ) {
               
                
            }
        }
    }
    
    
    
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description - insérer une ligne de contrat lors de l'insertion du contrat si  le contrat est avec RAS
    * @param list<ContractLine__c> - 
    * @return void  
    */
    public static void afterInsertHandler(List<Contract__c> newContract){
        Set<Id> contracIds = new Set<Id>();
        List<Contract__c> contractsDecompte = new List<Contract__c>();
        
        for( Contract__c c : newContract){


            if(c.RecordTypeId == ObjectUtils.recordTypeIdByDevName(EM008_Contract.SOBJECT_API_NAME, EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME)
             && PAD.bypassInsertLinePermission == false ){
                contractsDecompte.add(c);
            }
        }
        System.debug('contracIds '+contracIds);
        
        if( contractsDecompte != null && contractsDecompte.size() > 0 ){
            EM008_Contract.initDecompteDefaultLines(contractsDecompte);
        }
    }

    /**
    * @Description      :   global function for before insert trigger of Contract.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   newContracts	=> new Contracts
    * 					:   
    * @Return           :   void
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    public static void handleBeforeInsert(List<Contract__c> newContract){
        List<Contract__c> contractToAddHoldbackPercentage = new List<Contract__c>();
        for( Contract__c contrat : newContract ){

            if( String.isNotEmpty(contrat.Country__c) && contrat.RecordTypeId == ObjectUtils.recordTypeIdByDevName(EM008_Contract.SOBJECT_API_NAME , EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME ) ){
                contractToAddHoldbackPercentage.add(contrat);
            }            
        }
        if( contractToAddHoldbackPercentage.size() > 0 ){
            SM015_ContractTriggerHandler.addHoldbackPercentage(contractToAddHoldbackPercentage);
        }
    }
    
    public static void addHoldbackPercentage(List<Contract__c> contracts){
        
        Map<String, Decimal> mapCountryHoldBackPercentage = EM031_HoldbackMdt.getMapCountryHoldbackPercentage();
        for(Contract__c contract : contracts){
            if( mapCountryHoldBackPercentage.containsKey(contract.Country__c) ){
                contract.TECH_GlobalHoldback__c = mapCountryHoldBackPercentage.get(contract.Country__c);
            }else{
                contract.TECH_GlobalHoldback__c = 0;
            }
        }
    }
      /**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description - remplir le champ Country__c au niveau du contrat par le pays de l'entite choisi
	 */
        public static void FillInContractCountry(List<Contract__c> newContract){
        
        List<Contract__c> listContract = new List<Contract__c>();
        Map<Id , Entity__c> EntityWithContractIdMap = EM018_Entity.getMapEntityWithContractId(newContract);
            
            for (Contract__c contrat : newContract) {
            contrat.Pays__c=EntityWithContractIdMap.get(contrat.Id).Pays__c;
            }
                
        }

}