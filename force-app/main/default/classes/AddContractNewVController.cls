/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description  - Ajouter une nouvelle version du contrat
*/
public with sharing class AddContractNewVController {
    /**
      *  @author D&A TECHNOLOGIES
      * @date Création 
      * @description Method to clone contract
      * @param record Id of the current contract
      * @return recordId of the new cloned contract
     
      */
     @AuraEnabled
     public static Id cloneContract(Id recordId , Boolean closeContract){
          Set<Id> lstRecordId = new Set<Id>{recordId};
          List<Contract__c> contractCloned = new List<Contract__c>(); 
         contractCloned = SM003_AddContractNewVersion.cloneContracts(lstRecordId,'', closeContract);
         if(!contractCloned.isEmpty()){
             return  contractCloned[0].Id;
         }
         return null;
     }
     /**
      *  @author D&A TECHNOLOGIES
      * @date Création 
      * @description Method to get users that can modify the contract
      * @param record Id of the current contract
      * @return Id List of the users that can modify the contract
   
      */
     @AuraEnabled
     public static List<Id> getAllowedUsersByContractIds(Id recordId){
         Set<Id> recordIds = new Set<Id>{recordId};
         Map<Id,List<Id>> usersMap = new Map<Id,List<Id>>();
         usersMap = SM003_AddContractNewVersion.getAllowedUsersByContractIds(recordIds);
         if(usersMap != null){
             return usersMap.get(recordId);
         }
         return null;
         
     }
     /**
      *  @author D&A TECHNOLOGIES
      * @date Création 
      * @description Method to get contract status
      * @param record Id of the current contract
      * @return String status value
      * @ modification
      */
     @AuraEnabled
     public static String getMaptStatusById(Id recordId){
        Set<Id> recordIds = new Set<Id>{recordId};
        Map<Id,String> statusMap = new Map<Id,String>();
        statusMap = SM003_AddContractNewVersion.getMaptStatusById(recordIds);
        if(statusMap!=null && statusMap.size() > 0){
            return statusMap.get(recordId);
        }
        return null;    
    }
 }