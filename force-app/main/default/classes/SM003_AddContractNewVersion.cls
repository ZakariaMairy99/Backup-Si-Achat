/**
* @author D&A TECHNOLOGIES
* @date Modification 
* @description SM003 - Ajouter une nouvelle version du contrat
*/
public with sharing class SM003_AddContractNewVersion {
    
      /**
    * @author D&A TECHNOLOGIES
    * @description  cloner un contrat
    */
    public static List<Contract__c> cloneContracts(Set<Id> recordIds,String method , Boolean closeContractFromIndexing ){ 
        List<Contract__c> contracts = new List<Contract__c>();
        List<Contract__c> cloneContracts = new List<Contract__c>();
        Map<Id,List<ContractLine__c>> contractLines = new Map<Id,List<ContractLine__c>>();
        List<ContractLine__c> clonedContractLines = new List<ContractLine__c>();
        List<ContractLine__c> milestoneCL = new List<ContractLine__c>();
        List<ContractLine__c> milestoneCLToChangeStatus = new List<ContractLine__c>();
        Set<Id> castedRecordIds = new Set<Id>();
        List<ContractLine__c> contractLinesToInsert = new List<ContractLine__c>();   
        if(!recordIds.isEmpty()){ 
            //Si le contrat est de type : contrat avec jalon on change le statut des jalons à 'Abondonné'
            milestoneCL = EM009_ContractLine.getListByContractIds(recordIds);
            for( ContractLine__c cl :  milestoneCL){
                if(cl.RecordTypeId == EM009_ContractLine.MILESTONE_RECORDTYPE_ID ){
                    cl.Status__c = EM009_ContractLine.STATUS_ABONDONNE;
                    milestoneCLToChangeStatus.add(cl);
                }
            }
            //On parcours les contrats et on les clones 
            contracts = EM008_Contract.getListByIds(recordIds);
            contractLines = EM009_ContractLine.getMapOfContractLineByIds(recordIds);
            Map<Id,Contract__c> ClonedContratMap = new Map<Id,Contract__c>();
            for( Contract__c contrat:contracts){

                List<Contract__c> Listc= new List<Contract__c>{contrat};
                Contract__c ContractToClone=Listc.deepClone().get(0);
                ClonedContratMap.put(contrat.Id,ContractToClone);
           }
            // On parcours les contrats clonés, on modife les champs 'InitialContract__c' et 'ContractVersionNumber__c'
            // InitialContract__c aura l'Id du contrat inial et ContractVersionNumber__c le numéro du version actuelle
            for (Id key : ClonedContratMap.keySet()) {            
                Contract__c CurrentContrat = ClonedContratMap.get(key);
                if(CurrentContrat.InitialContract__c == null){
                    CurrentContrat.InitialContract__c = key;
                }
                CurrentContrat.ContractVersion__c = key;
                if(CurrentContrat.ContractVersionNumber__c != null){
                	CurrentContrat.ContractVersionNumber__c++;
                }
                // On modifie le statut 'Status__c' à 'En cours de creation'
                CurrentContrat.Status__c = EM008_Contract.APPROAVAL_STATUS_BEING_CREATED; 
                // initailiser le champs 'TECH_ApprovalProcessSteps__c' qui normalement contient les étapes des approbations
                CurrentContrat.TECH_ApprovalProcessSteps__c = null ; 
                //Si cette fonction est appelée par le batch qui crée des contrat 'tacite à reconduction', 
                //On renouvelle la date d'expiration = date expiration actuelle + (nombre de jour entre date debut et date d'expiration actuelle )
                //date début effective = 01 / 01 / nouvelle annee (car le batch s'executera 31/12 de chaque année)
                //et date fin effective = min (31/12/ annee courante , date d'expiration )
                if(method.equals(System.Label.TaciteReconductionRenewalBatch)){
                    Integer numberDays = (Integer)CurrentContrat.NbreOfDaysBetweenStartDateAndExpiration__c;
                    CurrentContrat.ExpirationDate__c= CurrentContrat.ExpirationDate__c.addDays(numberDays);
                    CurrentContrat.EffectiveStartDate__c=System.today().addDays(1);
                    CurrentContrat.EffectiveEndDate__c=Date.newInstance(System.today().year(), 12, 31)<CurrentContrat.ExpirationDate__c?
                                    Date.newInstance(System.today().year(), 12, 31) : CurrentContrat.ExpirationDate__c ;

                }
                //Si cette fonction est appelée par le batch qui crée des contrat 'RenewalContractBatch', 
                //On renouvelle la date début effective = 01/01 / nouvelle année 
                //date fin effective  =  min (31/12/nouvelle annee et date d'expiration ) 
                
                else if(method.equals(System.Label.CreateRenewalContractBatch)){
                    CurrentContrat.EffectiveStartDate__c=Date.newInstance(System.today().year()+1, 1, 1);
                    CurrentContrat.EffectiveEndDate__c=Date.newInstance(System.today().year()+1, 12, 31)<CurrentContrat.ExpirationDate__c
                            ? Date.newInstance(System.today().year()+1, 12, 31) 
                            : CurrentContrat.ExpirationDate__c;

                }


                cloneContracts.add(CurrentContrat);             
            }
            // bypassInsertLinePermission = true pour qu'il n'y aura pas d'insertion auto des lignes : le cas de decompte
            PAD.bypassInsertLinePermission = true;
            insert cloneContracts;
            PAD.bypassInsertLinePermission = false;
            //Si le contrat est de type 'Condition tarifaire', 'Décompte' on clone les lignes également
            for(Contract__c contrat : cloneContracts){
                List<ContractLine__c> contractLinesById = new List<ContractLine__c>(); 
                contractLinesById = contractLines.get(contrat.ContractVersion__c);
                if(!(contractLinesById == null)){
                    clonedContractLines = contractLinesById.deepClone();
                    for(ContractLine__c contractLine : clonedContractLines){
                        if(contractLine.RecordType.DeveloperName==EM009_ContractLine.PRICING_CONDITIONS_RECORD_TYPE_DEV_NAME || 
                           contractLine.RecordType.DeveloperName==EM009_ContractLine.DECOMPTE_LINE_RECORD_TYPE_DEV_NAME ){
                            contractLine.Contract__c =  contrat.Id;
                            contractLinesToInsert.add(contractLine);
                        }
                    }
                }
            // Si cette fonction est appelée par le batch qui crée des contrat 'tacite à reconduction'
            // on soumit les contrats crées automatiquement pour l'approbation  
            if(method.equals(System.Label.TaciteReconductionRenewalBatch)){ 

                 ApprovalProcessActionsController.submitProcessAction(contrat.Id, System.Label.CommentaireRenouvellementContrat);
            }else if(method.equals(System.Label.CreateRenewalContractBatch)){
                ApprovalProcessActionsController.submitProcessAction(contrat.Id, System.Label.CommentaireCreationNouvelleVersionAutomatique);
           }


            }
            if(contractLinesToInsert.size()>0){
                insert contractLinesToInsert;
            }
            for(Contract__c contract : contracts){
                contract.TECH_IsClosed__c = true;
                // si la version précèdente du  contrat n'a pas été approuvé, on change le statut à 'rejeté'
                if( contract.Status__c  != EM008_Contract.APPROAVAL_STATUS_APPROVED ){
                    contract.Status__c = EM008_Contract.APPROAVAL_STATUS_REJECTED;
                }
                // Si le param closeContractFromIndexing = true , on ferme le contrat pour ne plus indexer des factures 
                // sur la version précèdente
                if( closeContractFromIndexing == true  ){
                    contract.CloseContract__c = true ;
                    contract.ClosingDate__c =  System.today() ; 
                }
                                

            }
            
            ObjectUtils.updateByPassingValidation(contracts);
            ObjectUtils.updateByPassingValidation(milestoneCLToChangeStatus);
            return cloneContracts;
        }
    return null;
    } 
      /**
    * @author D&A TECHNOLOGIES
    * @description permet d'avoir une liste des Ids des utilisateurs qui peuvent modifier un contrat
    * @param  recordId - Id du contrat
    * @return List<Id>  - liste des Id des utilisateurs
    */
    public static Map<Id,List<Id>> getAllowedUsersByContractIds(Set<Id> recordIds){
        return EM008_Contract.getAllowedUsersByContractIds(recordIds);
    }
     /**
    * @author D&A TECHNOLOGIES
    * @date Modification 
    * @description permet d'avoir un
    * @param  recordIds - Set d'Id du contrat
    * @return Map<Id,String>  - Map d Id et valeur de status
    */
    public static Map<Id,String> getMaptStatusById(Set<Id> recordIds){
        return EM008_Contract.getMaptStatusById(recordIds);
    }
}