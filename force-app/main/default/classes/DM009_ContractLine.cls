/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Datas Manager 009 - Gestion l'objet ContractLine
*/
public with sharing class DM009_ContractLine {
    
    private static String CLASS_NAME = 'DM009_ContractLine';
    
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('ContractLine__c');
   private final static Id milestoneRecordTypeId=ObjectUtils.recordTypeIdByDevName(EM009_ContractLine.SOBJECT_API_NAME , EM009_ContractLine.MILESTONE_RECORD_TYPE_DEV_NAME);
   private final static Id milestoneContractRecordTypeId=ObjectUtils.recordTypeIdByDevName(EM008_Contract.SOBJECT_API_NAME , EM008_Contract.MILESTONE_RECORD_TYPE_DEV_NAME);

    /**
    * @Description      :   This method returns list of contract lines by contract lines ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   contractLineIds => Set of contract line Id(s)
    * @Return           :   List<ContractLine__c> list of contract lines
    * @Modification Log :
  
    * -------------------------------------------------------------------------------------
    **/
    public static List<ContractLine__c> getListByIds(Set<Id> contractLineIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[contractLineIds] :' + contractLineIds);
        
        List<ContractLine__c> contracLineList = new List<ContractLine__c>();
        
        if (contractLineIds != null && contractLineIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ', contract__r.RecordType.DeveloperName  ,PurchaseFamilyCode__r.PurchaseFamilyCode__c,contract__r.TotalAmountOfContract__c,'+
            'Contract__r.country__c,CostCenter__r.CostCenterCode__c , Contract__r.Frequency__c , Contract__r.ExpirationDate__c , Contract__r.WithRas__c , Contract__r.RASAmount__c FROM ContractLine__c WHERE Id IN :contractLineIds';
            contracLineList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + contracLineList);
        return contracLineList;
    }
    
    public static List<ContractLine__c> getListAvanceLinesByContractIds(Set<Id> contractIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListAvanceLinesByContractIds', '[contractIds] :' + contractIds);
        
        List<ContractLine__c> ContractLineList = new List<ContractLine__c>();
        
        if (contractIds != null && contractIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM ContractLine__c WHERE Contract__c IN :contractIds '
            +' AND isAvance__c = true';
            ContractLineList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getListAvanceLinesByContractIds', '[RESULTS] :' + ContractLineList);
        return ContractLineList;
    }
    
    /**
    * @Description      :   This method returns list of invoices by invoices ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   contractIds 			=> Set of contract Id(s)
    * @Return           :   List<ContractLine__c>	=> list of contract lines of contracts
    * @Modification Log :
  
    * -------------------------------------------------------------------------------------
    **/
    public static List<ContractLine__c>  getContractPricingConditionsLines(Set<Id> contractIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getContractPricingConditionsLines', '[contractIds] :' + contractIds);
        
        List<ContractLine__c> ContractLineList = new List<ContractLine__c>();
        
        if (contractIds != null && contractIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM ContractLine__c WHERE Contract__c IN :contractIds '
            +' AND RecordType.DeveloperName= \'' + EM009_ContractLine.PRICING_CONDITIONS_RECORD_TYPE_DEV_NAME + '\'';
            ContractLineList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getContractPricingConditionsLines', '[RESULTS] :' + ContractLineList);
        return ContractLineList;
    }
        /**
      * @author 
      * @date 
      * @description- retourne List des LC par Id du contrt
      * @param Set<Id> - ensemble des Id des contrats
      * @return liste  des ligne contrat associées
      * @Modif Ajout de  Contract__c.Frequency__c , Contract__r.ExpirationDate__c dans la requête
      */
    public static List<ContractLine__c> getListByContractIds(Set<Id> contractIds) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByPoIds', '[contractIds] :' + contractIds);
        
        List<ContractLine__c> polList = new List<ContractLine__c>();

        if (contractIds != null && contractIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ', RecordType.DeveloperName,PurchaseFamilyCode__r.PurchaseFamilyCode__c,'
            +' contract__r.TotalAmountOfContract__c,Contract__r.country__c,CostCenter__r.CostCenterCode__c , '
            +' Contract__r.Frequency__c , Contract__r.NomFournisseur__c , Contract__r.NomFournisseur__r.BankKey__c  , '+
            'Contract__r.ExpirationDate__c FROM ContractLine__c WHERE contract__c IN :contractIds';
            polList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByPoIds', '[RESULTS] :' + polList);

        return polList;
    }
                        
  /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode qui permet calculer le montant de la TVA 
      * @param Set<Id> - jalons
      * @return void 
      */
      public static void UpdateCLMontantTVA(Set<Id> contractLineIds){

        PAD.debugLogBegin(CLASS_NAME, 'UpdateCLMontantTVA', '[contractIds] :' + contractLineIds);
        
        List<ContractLine__c> clList = new List<ContractLine__c>();

        if (contractLineIds != null && contractLineIds.size() > 0) {
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ', TVACode__r.VAT__c  FROM ContractLine__c WHERE Id IN :contractLineIds'+
            ' AND TVACode__r.VAT__c!=null AND HTAmount__c!=null';
            clList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
            System.debug('after executing query '+clList);

            for(ContractLine__c cl :clList){
                cl.TVAAmount__c=(cl.HTAmount__c*cl.TVACode__r.VAT__c)/100;
                System.debug('TVAAmount__c  '+cl.TVAAmount__c);
            }
        }        
        PAD.debugLogEnd(CLASS_NAME, 'UpdateCLMontantTVA', 'After Update TVA Amount [RESULTS] :' + clList);
        if (clList != null && clList.size() > 0){
            ObjectUtils.updateByPassingValidation(clList);
        }
          
    } 

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description methode qui permet de modiifer le montant HT des LC qui suivent lorsqu'une LC est modifiée
     * @param list<ContractLine__c> - List des LC dont le Montant a été modifié
     * @return void 
     */
    public static void UpdateCLHTAmount(List<ContractLine__c> clList ){  

        PAD.debugLogBegin(CLASS_NAME, 'UpdateCLHTAmount', '[contractIds] :' + clList);
        Set<String> names=new Set<String>();
        Set<Id> contractIds=new Set<Id>();
        List<ContractLine__c> clLisToUpdate = new List<ContractLine__c>();
        Map<Id,Decimal> ContractIdAmountMap= new Map<Id,Decimal>();
        Map<Id,Boolean> ContractIdIsRASMap= new Map<Id,Boolean>();

        if (clList != null && clList.size() > 0) {
            for(ContractLine__c cl :clList){
                names.add(cl.Name);
                contractIds.add(cl.Contract__c);
                ContractIdAmountMap.put(cl.Contract__c, cl.HTAmount__c);
                ContractIdIsRASMap.put(cl.Contract__c, cl.TECH_IsGeneratedForRAS__c);
            }
            System.debug('ContractIdIsRASMap '+ ContractIdIsRASMap);
            String soqlQuery2 = 'SELECT Id, Name , TVACode__c ,  HTAmount__c ,Contract__c , TECH_IsGeneratedForRAS__c from '
            +'ContractLine__c WHERE Contract__c IN :contractIds and  Name>:names';

            clLisToUpdate=new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery2));
            if(clLisToUpdate !=null && clLisToUpdate.size()>0){
                for(Id  idC: ContractIdAmountMap.keySet() ){
                    Decimal  HTAmount=ContractIdAmountMap.get(idC);
                    for(ContractLine__c cl :clLisToUpdate ){
                        if(cl.Contract__c==idC && cl.TECH_IsGeneratedForRAS__c==ContractIdIsRASMap.get(cl.Contract__c)){
                            cl.HTAmount__c=HTAmount;
                            cl.TECH_IsTriggerActivated__c = true;
                        }
                    }
                }
                PAD.debugLogEnd(CLASS_NAME, 'UpdateCLHTAmount', 'before Update HT Amount [RESULTS] :' + clLisToUpdate);
                ObjectUtils.updateByPassingValidation(clLisToUpdate);
            }

        }
    
    } 
 
    /**
         * @author D&A TECHNOLOGIES
         * @date Création 
         * @description - obtenir les jalons d'un contrat
         * @param Set<Id> - Contract Id 
         * @return List<ContractLine__c>: liste des ligne de contrat de type jalon 
     */
    public static List<ContractLine__c> GetMileStonesByContractId(Set<Id> contractIds  ){
        String soqlQuery = 'SELECT ' + ALL_FIELDS + ' , PurchaseFamilyCode__r.Name,CostCenter__r.Name , Budget__r.Name  FROM ContractLine__c'
            +' WHERE contract__c IN :contractIds and RecordType.DeveloperName=\'' + EM009_ContractLine.MILESTONE_RECORD_TYPE_DEV_NAME + '\' and Status__c!=\'Envoyé\' order by MilestoneDate__c ';          
        System.debug(' soqlQuery '+soqlQuery);
        List<ContractLine__c>  clList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        System.debug(' clList '+clList.size());

        if(clList!=null && clList.size()>0){
            return clList;
        }
        return null;    
    }
    /**
         * @author D&A TECHNOLOGIES
         * @date Création 
         * @description - obtenir les jalons d'un contrat qui sont créés manuellement
         * @param Set<Id> - Contract Id 
         * @return List<ContractLine__c>: liste des ligne de contrat de type jalon 
     */
    public static List<ContractLine__c> GetManuallyCreatedMileStonesByContractId(Set<Id> contractIds  ){
        String soqlQuery = 'SELECT ' + ALL_FIELDS + ' , PurchaseFamilyCode__r.Name,CostCenter__r.Name , Budget__r.Name  FROM ContractLine__c'
            +' WHERE contract__c IN :contractIds and RecordType.DeveloperName=\'' + EM009_ContractLine.MILESTONE_RECORD_TYPE_DEV_NAME + '\' and Status__c!=\'Envoyé\' and TECH_IsGenerated__c = false order by MilestoneDate__c ';          
        System.debug(' soqlQuery '+soqlQuery);
        List<ContractLine__c>  clList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        System.debug(' clList '+clList.size());

        if(clList!=null && clList.size()>0){
            return clList;
        }
        return null;    
    }
 
    /**
         * @author D&A TECHNOLOGIES
         * @date Création 
         * @description - compter le nombre  des jalons d'un contrat
         * @param Set<Id> - Contract Id 
         * @return Integer - le nombre des jalons 
     */
    public static Integer countAllMilestonesOfContractByContractId(Set<Id> contractIds ){
        String soqlQuery ='SELECT ' + ALL_FIELDS + ' , PurchaseFamilyCode__r.Name,CostCenter__r.Name FROM ContractLine__c'
            +' WHERE contract__c IN :contractIds and RecordType.DeveloperName=\'' + EM009_ContractLine.MILESTONE_RECORD_TYPE_DEV_NAME + '\' and Status__c!=\'Envoyé\' order by MilestoneDate__c ';
        
        List<ContractLine__c>  clList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        if(clList!=null && clList.size()>0){
            return clList.size();
        }
        return 0;    
    }


    /**
         * @author D&A TECHNOLOGIES
         * @date Création 
         * @description insérer un jalon dont le montant = montat  RAS lorsque le contact
         *************** est avec RAS
     */
    public static void addMileStoneWhenContractIsWithRAS(Set<Id> clId){
        List<ContractLine__c> clListToInsert = new List<ContractLine__c>();
        List<ContractLine__c> clList = EM009_ContractLine.getListByIds(clId);
        Contract__c contract = EM008_Contract.getListByIds( new Set <Id>{clList[0].Contract__c})[0];
        Map<Id,VATCode__c> defaultVATMap = new Map<Id,VATCode__c>();
        List<VATCode__c>  defaultVATList= new List<VATCode__c>();


            defaultVATList = EM023_TVACode.getDefaultVATCode( new List<String>{contract.Entity__r.Pays__c} , new Set<Id>{contract.Entity__c});
            System.debug(' defaultVATList '+defaultVATList);
            for(VATCode__c v:defaultVATList){
                defaultVATMap.put(v.Entity__c ,v );
            }

    
                for(ContractLine__c CL :clList){
                        ContractLine__c newCLRas= new ContractLine__c(Contract__c =CL.Contract__c ,Entity__c = CL.Entity__c,
                        CompleteDescription__c='RAS', HTAmount__c = contract.RASAmount__c , TECH_IsGeneratedForRAS__c=true,
                        TECH_IsTriggerActivated__c = true ,TVACode__c=defaultVATMap.get(CL.Entity__c).Id , TECH_IsGenerated__c = true , 
                        Recurrent__c = true , MilestoneDate__c = CL.MilestoneDate__c , RecordTypeId = milestoneRecordTypeId ,
                        CostCenter__c = CL.CostCenter__c , PurchaseFamilyCode__c = CL.PurchaseFamilyCode__c );
                        clListToInsert.add(newCLRas);
                    
                    System.debug('clListToInsert '+clListToInsert);
                }
                if(clListToInsert!=null && clListToInsert.size()>0){
                    System.debug(' insert '+clListToInsert);
                    insert clListToInsert;
                }     
    }
        /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description delete generated milestones
      * @param Set<Id> - ensemble des Id des contrats
      * @return void 
      */
      public static void deleteGeneratedMilestones(Set<Id> clIds){

        String  soqlQuery = 'SELECT  Name FROM ContractLine__c WHERE Id IN :clIds  AND Status__c!=\'Envoyé\'';
        List<ContractLine__c>  clList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        delete clList;
    }
    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description delete generated milestones based on TECH_IsGenerated__c field
   
      * @param Id- contract Id 
      * @return void 
      */
        public static void deleteExistingMilestones(Id ContractId ){

        List<ContractLine__c>  clList= new List<ContractLine__c> ();        
        String  soqlQuery = 'SELECT  Name FROM ContractLine__c WHERE  TECH_IsGenerated__c = true  and Contract__c = :ContractId'; 
        System.debug('---> soqlQuery '+soqlQuery);
        System.debug('---> milestoneIds '+ContractId);
        clList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        if(clList.size()>0){
            delete clList;              
        }
    }
    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode qui retourne la requete dans le batch CreatInvoicesBeforeMilestonesDateBatch
      ***** Lla requete va permettre de selectionner tout les milestones dont MilestoneDate__c-2j ==  Aujourdh'ui
      * @param
      * @return la requete 
      */
      public static String getCreateInvoicesBeforeMilestonesDateBatchQuery(){
        Date Today = date.newInstance(System.Today().year(), System.Today().month(), System.Today().day());
        return ' SELECT  Id, Name  , MilestoneDate__c , Contract__c , Entity__c  , Contract__r.NomFournisseur__c ,'+
        ' HTAmount__c,  TVACode__c  ,  PurchaseFamilyCode__c , CostCenter__c ,TTCAmount__c , TVAAmount__c ,'+
        ' TTCAmountInvoiced__c , CompleteDescription__c	 ,TECH_IsGeneratedForRAS__c from ContractLine__c '+
        ' where MilestoneDate__c <= '+String.valueOf(Today)+' and Status__c = \''+EM009_ContractLine.STATUS_ENCOURS+'\' '+
        ' and RecordType.DeveloperName=\'' + EM009_ContractLine.MILESTONE_RECORD_TYPE_DEV_NAME + '\' and TECH_MilestoneHasError__c = false ';
    

      } 
    
    public static List<ContractLine__c> getListByAssetCodeIds(Set<Id> assetCodeIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListByAssetCodeIds', '[assetCodeIds] :' + assetCodeIds);

        List<ContractLine__c> plList = new List<ContractLine__c>();

        if (assetCodeIds != null && assetCodeIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM ContractLine__c WHERE AssetNumber__c IN :assetCodeIds';
            plList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByAssetCodeIds', '[RESULTS] :' + plList);
        return plList;
    }
}