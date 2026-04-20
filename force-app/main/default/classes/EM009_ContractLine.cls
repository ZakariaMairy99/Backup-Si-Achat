/**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description Entity manager pour gérer les ligne de contrat 
    */
public with sharing class EM009_ContractLine {
    
    private static String CLASS_NAME = 'EM009_ContractLine';
    public  final static String SOBJECT_API_NAME  = 'ContractLine__c';

    public final static String MILESTONE_FIELDSET_NAME='FieldSetMilestone';
    public final static String PRICING_CONDITIONS_RECORD_TYPE_DEV_NAME = 'PricingConditions';
    public final static String  MILESTONE_RECORD_TYPE_DEV_NAME='Milestone';
    public final static String  STATEMENT_RECORD_TYPE_DEV_NAME='Statement';
    public final static String  DECOMPTE_LINE_RECORD_TYPE_DEV_NAME = 'Decompte';

    public final static String STATUS_ENCOURS='En cours';
    public final static String STATUS_ENVOYE='Envoyé';
    public final static String STATUS_ABONDONNE='Abondonné';
    public final static Id MILESTONE_RECORDTYPE_ID=	ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME ,MILESTONE_RECORD_TYPE_DEV_NAME);
	public final static Id PRICINGCONDITIONS_RECORDTYPE_ID=	ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME ,PRICING_CONDITIONS_RECORD_TYPE_DEV_NAME);
	public final static Id DECOMPTE_RECORDTYPE_ID=	ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME ,DECOMPTE_LINE_RECORD_TYPE_DEV_NAME);
    public final static String RAS = 'RAS';

 
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description permet d'avoir les lignes de contrats des Id des contrat passés en paramètre
    * @param  List<Id> recordIds : liste des Id de contrat
    * @return Map<Id,List<ContractLine__c>>
    * @  modification  => utilisation des Id au lieu des Strings  et de Set<Id> au 
    * lieu des List<String>
    */
    public static Map<Id,List<ContractLine__c>> getMapOfContractLineByIds(Set<Id> recordIds){
        Map<Id, List<ContractLine__c>> contratWithCLMap = new Map<Id, List<ContractLine__c>>();
        List<ContractLine__c> contractList = DM009_ContractLine.getListByContractIds(recordIds);
        for (ContractLine__c contract : contractList) {
            if (contratWithCLMap.get(contract.Contract__c) != null) {
                contratWithCLMap.get(contract.Contract__c).add(contract);
            } else {
                contratWithCLMap.put( contract.Contract__c,new List<ContractLine__c>{ contract } );
            }
        }
        return contratWithCLMap;

    }

    /**
    * @Description      :   This method returns PricingConditionsLines of contracts passed in parameter.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   contractLineIds => Set of contract line Id(s)
    * @Return           :   List<ContractLine__c> list of pricing condition contract lines
    * @Modification Log :

    * -------------------------------------------------------------------------------------
    **/
    public static List<ContractLine__c> getListPricingConditionsLinesByContractIds(Set<Id> contractIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListPricingConditionsLinesByContractIds', '[contractIds] :' + contractIds);
        
        List<ContractLine__c> contractsLines = DM009_ContractLine.getContractPricingConditionsLines(contractIds);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListPricingConditionsLinesByContractIds', '[RESULTS] :' + contractsLines);
        return contractsLines;
    } 
        
    public static Map<Id,List<ContractLine__c>> getContractPricingConditionsLinesByContractId(Set<Id> contractIds){        
        PAD.debugLogBegin(CLASS_NAME, 'getContractLinesByContractId', '[contractIds] :' + contractIds);
        List<ContractLine__c> contractsLines = new List<ContractLine__c>();
        Map<Id,List<ContractLine__c>> contractLinesMap = new Map<Id,List<ContractLine__c>>();
        List<ContractLine__c> contractLinesById = new List<ContractLine__c>();
        Integer indexOfLastIdProcessed = 0;
        Id idCurrentProcessed;
        if(!contractIds.isEmpty()){
            contractsLines = DM009_ContractLine.getContractPricingConditionsLines(contractIds);
            for(ContractLine__c contractLine : contractsLines){  
                if(contractLinesMap.isEmpty()){
                    contractLinesById.add(contractLine);
                    idCurrentProcessed = contractLine.Contract__c;
                    if(idCurrentProcessed != contractLine.Contract__c || (contractsLines.size() - 1) == indexOfLastIdProcessed){
                        contractLinesMap.put(idCurrentProcessed,contractLinesById);
                    }
                }else if(idCurrentProcessed != contractLine.Contract__c){
                    contractLinesMap.put(idCurrentProcessed,contractLinesById);
                    idCurrentProcessed = contractLine.Contract__c;
                }else if(idCurrentProcessed == contractLine.Contract__c){
                    contractLinesById.add(contractLine);
                    if((contractsLines.size() - 1) == indexOfLastIdProcessed){
                        contractLinesMap.put(idCurrentProcessed,contractLinesById);
                    }
                }
                indexOfLastIdProcessed++;
            }
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getContractLinesByContractId', '[RESULTS] :' + contractLinesMap);
        return contractLinesMap;
    }

    /**
    * @Description      :   This method returns contract lines by contract ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   contractLineIds => Set of contract line Id(s)
    * @Return           :   List<ContractLine__c> list of contract lines
    * @Modification Log :

    * -------------------------------------------------------------------------------------
    **/
    public static List<ContractLine__c> getListByIds(Set<Id> contractLineIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[contractLineIds] :' + contractLineIds);

        List<ContractLine__c> contracLineList = DM009_ContractLine.getListByIds(contractLineIds);

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + contracLineList);
        return contracLineList;
    }
    
    public static List<ContractLine__c> getListAvanceLinesByContractIds(Set<Id> contractIds){
        return DM009_ContractLine.getListAvanceLinesByContractIds(contractIds);
    }
    
   /**
    * @author Hamza CHAOUI
    * @date Création 16/06/2020
    * @description 
    */
    public static List<ContractLine__c> getListByContractIds(Set<Id> contractIds){                                            
        return DM009_ContractLine.getListByContractIds(contractIds);
    }



                            
    /**
      * @author D&A TECHNOLOGIES
      * @date Création
      * @description methode qui permet calculer le montant de la TVA 
      * @param list<ContractLine__c> - jalons saisis manuellement
      * @return void 
      */

    public static void UpdateCLMontantTVA(Set<Id> contractLineIds){
        DM009_ContractLine.UpdateCLMontantTVA(contractLineIds);
    }
 
     /**
      * @author D&A TECHNOLOGIES
      * @date Création
      * @description methode qui permet calculer le montant de la TVA 
      * @param list<ContractLine__c> - jalons saisis manuellement
      * @return void 
      */
      public static void UpdateCLHTAmount(List<ContractLine__c> contractLine ){
          DM009_ContractLine.UpdateCLHTAmount(contractLine);
      }

      
    /**
         * @author D&A TECHNOLOGIES
         * @date Création
         * @description - obtenir les jalons d'un contrat
         * @param Set<Id> - Contract Id 
         * @return List<ContractLine__c>: liste des ligne de contrat de type jalon 
     */
    public static List<ContractLine__c> GetMileStonesByContractId(Set<Id> contractIds ){
       return DM009_ContractLine.GetMileStonesByContractId(contractIds );
    }
    
    /**
         * @author D&A TECHNOLOGIES
         * @date Création
         * @description - obtenir les jalons d'un contrat  qui sont créés manuellement
         * @param Set<Id> - Contract Id 
         * @return List<ContractLine__c>: liste des ligne de contrat de type jalon 
     */
    public static List<ContractLine__c> GetManuallyCreatedMileStonesByContractId(Set<Id> contractIds ){
       return DM009_ContractLine.GetManuallyCreatedMileStonesByContractId(contractIds );
    }
     
     /**
         * @author D&A TECHNOLOGIES
         * @date Création
         * @description insérer un jalon dont le montant = montat  RAS lorsque le contact
         *************** est avec RAS
     */
    public static void addMileStoneWhenContractIsWithRAS(Set<Id> clIds){
         DM009_ContractLine.addMileStoneWhenContractIsWithRAS(clIds);
    }

     /**
      * @author D&A TECHNOLOGIES
      * @date Création
      * @description delete generated milestones
      * @param Set<Id> - ensemble des Id des contrats
      * @return void 
      */
      public static void deleteGeneratedMilestones(Set<Id> clIds){
        DM009_ContractLine.deleteGeneratedMilestones(clIds);

    }
        /**
         * @author D&A TECHNOLOGIES
         * @date Création
         * @description - compter le nombre  des jalons d'un contrat
         * @param Set<Id> - Contract Id 
         * @return Integer - le nombre des jalons 
     */
    public static Integer countAllMilestonesOfContractByContractId(Set<Id> contractIds ){
       return DM009_ContractLine.countAllMilestonesOfContractByContractId(contractIds);
    }

        /**
      * @author D&A TECHNOLOGIES
      * @date Création
      * @description delete generated milestones based on an existing milestones
      * @param Id- contract Id 
      * @return void 
      */
      public static void deleteExistingMilestones(Id contractId){
        DM009_ContractLine.deleteExistingMilestones(contractId);
    }

    /**
      * @author D&A TECHNOLOGIES
      * @date Création
      * @description methode qui retourne la requete dans le batch CreateInvoicesBeforeMilestonesDateBatch
      ***** la requete va permettre de selectionner tout les milestones dont MilestoneDate__c-2j ==  Aujourdh'ui
      * @param
      * @return la requete 
      */
      public static String getCreateInvoicesBeforeMilestonesDateBatchQuery (){
        return  DM009_ContractLine.getCreateInvoicesBeforeMilestonesDateBatchQuery();
    }
    
    public static List<ContractLine__c> getListByAssetCodeIds(Set<Id> assetCodeIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListByAssetCodeIds', '[assetCodeIds] :' + assetCodeIds);
        
        List<ContractLine__c> plList = DM009_ContractLine.getListByAssetCodeIds(assetCodeIds);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByAssetCodeIds', '[RESULTS] :' + plList);
        return plList;
    }
}