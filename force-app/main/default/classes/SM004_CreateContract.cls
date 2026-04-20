/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Create contract is SM used by the trigger 
*/
public with sharing class SM004_CreateContract {
     
    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 
     * @description Method to process Effective Dates (Start & End)
     * @param List of contracts  
     * @return void
     */
    public static void effectiveDateProcessing(List<Contract__c> newContracts){
        System.debug(' effectiveDateProcessing ');
            for(Contract__c contract : newContracts){
                // si il s'agit de la première version
               if(contract.InitialContract__c==null){
                    contract.EffectiveStartDate__c = contract.ContractStartDate__c;
                    if(contract.ExpirationDate__c > (date.newInstance(contract.ContractStartDate__c .year(),12,31))){
                        contract.EffectiveEndDate__c = date.newInstance(contract.ContractStartDate__c.year(),12,31);
                    }else{

                        contract.EffectiveEndDate__c = contract.ExpirationDate__c;
                    }
                }
            }
        }

    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 
     * @description le champs "NbreOfDaysBetweenStartDateAndExpiration__c" sera utilisé lors de renouvellement d'un contrat à tacite de reconduction
     * @param List of contracts  
     * @return void
     */
    public static void CalculateNombreOfDaysBetweenStartDateAndExpirationDate(List<Contract__c> newContracts){
        System.debug(' effectiveDateProcessing ');
            for(Contract__c contract : newContracts){
                // si il s'agit de la première version
               if(contract.InitialContract__c==null){
                contract.NbreOfDaysBetweenStartDateAndExpiration__c=contract.ContractStartDate__c.daysBetween(contract.ExpirationDate__c);
                }
            }
        }
}