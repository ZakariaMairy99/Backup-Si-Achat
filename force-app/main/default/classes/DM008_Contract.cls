/**
* @author D&A TECHNOLOGIES
* @date Création µ
* @date Modification 
* @description Datas Manager 008 - Gestion l'objet Contract
*/
public with sharing class DM008_Contract {
    
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Contract__c');
    private static final String OBJECT_API_NAME = 'Contract__c';
     /** 
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description permet d'avoir les contrat par Id
    * @param  Set<Id>   recordIds : ensemble des Id de contrat
    * @return List<Contract__c> - liste des contrats
    * @  modification => utilisation des Set<Id> au lieu des List<Id>
    */
     public static List<Contract__c> getListByIds(Set<Id> recordIds){
        String soqlQuery = 'SELECT ' + ALL_FIELDS + ', Entity__r.Pays__c FROM Contract__c WHERE Id IN :recordIds';
         List<Contract__c>  ContractList = new List<contract__c>((List<contract__c>)Database.query(soqlQuery));
          return ContractList;
    }

       /** 
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description permet de retourner la requête à utiliser dans le Batch/ la requete permet d'avoir tous les contrats
    //dont la date expiration> 31 decembre de l'annee courante , status contrat= 'Actif'
    * @param  Status- nbrOfDays 
    * @return String - requête
    */
    public static String getRenewalBatchQuery(String Status){
     
      date LastDayOfYear=  date.newInstance(System.today().year(),12,31);
      return  'SELECT Id,Name,NomFournisseur__c,ContractStartDate__c,ExpirationDate__c,Entity__c,MinimumContratcAmountHT__c,'+
      ' NbrOfDaysToContractExpDate__c, NotifyAmountEquOrInfToPerc__c, NbrNotifPerDayBeforeContractExp__c, SendReminderEveryNbrDays__c,'+
      'Frequency__c,Status__c, ContractStatus__c , BillingDate__c,ContractVersion__c , EffectiveStartDate__c, EffectiveEndDate__c,'+
      ' TotalTTCAmountInvoiced__c,Approval1__c, Approval2__c ,TacitlyRenewed__c,InitialContract__c , RecordTypeId , RecordType.DeveloperName ,'+
      'ChargeAmount__c ,AmountSpentLessThanPercent__c , Title__c ,Description__c,SendNotification__c , TotalAmountOfContract__c	,ToleranceAppOnTotalAmountPerc__c '+
      ' FROM Contract__c  WHERE ExpirationDate__c>'+String.valueOf(LastDayOfYear)+' AND ContractStatus__c=\'' + Status + '\'';
    }

       /** 
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description - get all versions of a contract 
    * @param Set<Id>- un ensemble des Id des contrats , 
    *        lastPartOfQuery : derniere partie de la requête contenant Limit offset
    * @return   List<Contract__c> - list of versions
    */
    public static List<Contract__c> geVersionListByIds(Set<Id> recordIds){
            Map<Id,Contract__c> mapContratById= new Map<Id,Contract__c>([SELECT Id,InitialContract__c FROM Contract__c WHERE Id IN :recordIds ]) ;
        
            Set<Id> idsOfInitialContract =new Set<Id>();
            for( Id contractId : mapContratById.keySet() ){
                if(mapContratById.get(contractId).InitialContract__c != null){
                  
                    idsOfInitialContract.add( mapContratById.get(contractId).InitialContract__c );
                }else{
                      // if initialContract is null , its the first version add the Id
                    idsOfInitialContract.add( mapContratById.get(contractId).Id );
                }
            }
            System.debug(IdsOfInitialContract);
            String  soqlQuery = 'SELECT ' + ALL_FIELDS + ' FROM Contract__c WHERE Id IN :idsOfInitialContract '+
                ' OR InitialContract__c IN  :idsOfInitialContract ORDER BY ContractVersionNumber__c DESC ';   
             List<Contract__c>  contractList = new List<contract__c>((List<contract__c>)Database.query(soqlQuery));
             if(contractList!=null && contractList.size()>0){
                return contractList;
             }else{
                return null;
             }     
    }

       
        /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode qui retourne le nombre total des versions du contrat 
      * @param Set<Id> - ensemble des Id des contrats
      * @return le nombre  des contrat 
      */
    public static Integer countVersionByIds(Set<Id> recordIds){
      
        return geVersionListByIds(recordIds)!=null ?
               geVersionListByIds(recordIds).size() : 
               0;        
    }
      /**
      * @author 
      * @date Création 
      
      * @param Set<Id> - ensemble des Id des contrats
      * @return le nombre  des contrat 
      */
    
    public static List<ContractLine__c> getListByContract(Set<Id> contractIds) {
       
        List<ContractLine__c> plList = new List<ContractLine__c>();

        if (contractIds != null && contractIds.size() > 0) {
            String soqlQuery = 'SELECT AssetNumber__r.statut__c FROM ContractLine__c WHERE Contract__c IN :contractIds';
            plList = new List<ContractLine__c>((List<ContractLine__c>)Database.query(soqlQuery));
        }
        return plList;
    }
    
        /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode qui retourne le nombre total des versions du contrat 
      * @param Set<Id> - ensemble des Id des contrats
      * @return le nombre  des contrat 
      */
    public static String getTaciteReconductionRenewalBatchQuery(){

  
        return 'SELECT Id,Name,NomFournisseur__c,ContractStartDate__c,ExpirationDate__c,Entity__c, RecordType.DeveloperName ,'+
        'MinimumContratcAmountHT__c, NbrOfDaysToContractExpDate__c, NotifyAmountEquOrInfToPerc__c,'+
        ' NbrNotifPerDayBeforeContractExp__c, SendReminderEveryNbrDays__c,Frequency__c,Status__c , '+
        ' BillingDate__c,ContractVersion__c , EffectiveStartDate__c, EffectiveEndDate__c, TotalTTCAmountInvoiced__c,'+
        ' Approval1__c, Approval2__c ,TacitlyRenewed__c ,InitialContract__c ,ChargeAmount__c ,  RecordTypeId , '+
        'AmountSpentLessThanPercent__c , Title__c  ,Description__c, SendNotification__c	, TotalAmountOfContract__c , Country__c ,'+
        'ToleranceAppOnTotalAmountPerc__c  from Contract__c '+
        'where TacitlyRenewed__c=true AND ExpirationDate__c=TODAY  and ContractStatus__c=\'' + EM008_Contract.STATUS_ACTIVE + '\'';
    }
    public static String getNotifactionAction(String sObjectApiName){
        return 'SELECT Id,ContractExpiredNotification__c,BudgetLimitAlertNotification__c,Country__c FROM '+sObjectApiName+' WHERE Country__c!=null AND (ContractExpiredNotification__c!=null OR BudgetLimitAlertNotification__c!=null)';
    }
    
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification 
    * @description get total amount of ttc 
    */
    public static Decimal getTotalAmountTTC(Id recordId){
        Decimal totalTTC=0;
        Contract__c con= [SELECT TotalAmountOfContract__c FROM  Contract__c where Id =:recordId ];

            return con.TotalAmountOfContract__c ;

    }


    //used in testClass
    public static List<Contract__c> getRecordsByFilter(String fields , String filter) {
        String finalQuery = 'SELECT '+fields+' FROM Contract__c ' + filter ;
        System.debug('Final Query::::' + finalQuery);
        List<Contract__c> recordList = database.query(finalQuery);
        return recordList;
    }
    

}