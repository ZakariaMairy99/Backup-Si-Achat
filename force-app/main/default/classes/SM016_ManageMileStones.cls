/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description Service manager 009 (Handler) for Contract line trigger. 
 */
public with sharing class SM016_ManageMileStones {

    private final static String CLASS_NAME = 'SM009_ContractLineTriggerHandler';
    
 
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description methode qui permet de créer les jalons pour les mois qui suivent
     * @param list<ContractLine__c> - jalons saisis manuellement
     * @return void qui permet de cloner un nombre de jalons tout en se basant sur les infos saisis dans le premier jalon,
     **********la date du jalon et sur la date d'expiration 
     */
    public static List<ContractLine__c> CreateMileStoneVersion(Set<Id> clIds  , Date EndDate){
        List<ContractLine__c> ContractLineListToinsert= new List<ContractLine__c>();
        List<AggregateResult> countContractLineByContractResult=new List<AggregateResult>();
        Integer numberOfMonthToAdd = 0;
        List<ContractLine__c> contractsLineList=new List<ContractLine__c>();
        Set<Id> jalonsId=new Set<Id>();
        Set<Id> contractsId=new Set<Id>();
        // Cette Map ne va contenir que les LC qui vont etre insérées/modifiées pour 
        // la première fois et qui sont de type jalonss et recurrent
        Map<Id, Integer> contractIdCountLCMap = new  Map<Id, Integer>();

        contractsLineList = EM009_ContractLine.getListByIds(clIds);
        for( ContractLine__c LC : contractsLineList){

            String frequence = LC.Contract__r.Frequency__c ;
            // en se basant sur la fréquence, on determine le nombre de mois à ajouter
            if(frequence=='Mois'){
                numberOfMonthToAdd = 1;
            } else if(frequence=='Trimestre'){
                numberOfMonthToAdd = 3;
            }  
            else if(frequence=='Semestre'){
                numberOfMonthToAdd = 6;
            } 
            // On calcule le nombre total des mois qui existe entre date du jalons et date d'expiration du contrat
            Integer TotalNumberOfMonths=LC.MilestoneDate__c.monthsBetween(EndDate);
            //  Si le nombre des mois à ajouter  n'est pas null 
            if(numberOfMonthToAdd != null && numberOfMonthToAdd != 0 ){
                // selon le nombre des mois à ajouter (1,3,6) et le nombre total des mois existant entre  Date du premier jalon
                // et Min(Date d'expiration du contrat , 31/12/Année courante), on calcule date jalon des LC à générer
                for(Integer i = 1; i <= TotalNumberOfMonths/numberOfMonthToAdd; i++){
                    List<ContractLine__c> Listcl = new List<ContractLine__c>{LC};
                    // On clone la ligne du contrat 
                    ContractLine__c ContractLineToClone=Listcl.deepClone().get(0);
                    // On met la date du jalon convenable
                    ContractLineToClone.MilestoneDate__c = ContractLineToClone.MilestoneDate__c.addMonths(numberOfMonthToAdd*i);
                    // le champs 'TECH_IsGenerated__c' c'est pour indiquer que lc est générée par le système et 
                    ContractLineToClone.TECH_IsGenerated__c = true;
                    ContractLineToClone.Status__c = EM009_ContractLine.STATUS_ENCOURS;
                    //On vérifie que la date du jalons suivant ne dépasse pas la date d'expiration
                    if(ContractLineToClone.MilestoneDate__c < LC.Contract__r.ExpirationDate__c && 
                    ContractLineToClone.MilestoneDate__c <= EndDate){

                        ContractLineListToinsert.add(ContractLineToClone);
                   
                    }
            }
            }

        }
        PAD.debugLogBegin(CLASS_NAME, 'handleAfterInsertAndUpdate', '[ContractLineList] :' + ContractLineListToinsert);

        if(ContractLineListToinsert.size()>0 && ContractLineListToinsert!=null){
            System.debug('LAILA generate jalon '+ContractLineListToinsert.size());
            insert ContractLineListToinsert;
            return ContractLineListToinsert;   
        }
         return null;
    }
        
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description methode qui permet calculer le montant de la TVA 
     * @param list<ContractLine__c> - jalons saisis manuellement
     * @return void 
     */
    public static void updateCLMontantTVA(list<ContractLine__c> newCL , Set<Id> tvaCodeIds){

        Set<Id> clSetToUpdateMontantTVA= new Set<Id>();
        PAD.debugLogBegin(CLASS_NAME, 'UpdateCLMontantTVA', '[newCL] :' + newCL);

        Map<Id,VATCode__c> mapVATCodeById = new Map<Id,VATCode__c>(EM023_TVACode.getListById(tvaCodeIds));
        //update Montant de la TVA pour toutes  les contrats
        for(ContractLine__c cl:newCL ){
            if(mapVATCodeById.containsKey(cl.TVACode__c) &&  mapVATCodeById.get(cl.TVACode__c).VAT__c!=null){
                cl.TVAAmount__c=( cl.HTAmount__c * mapVATCodeById.get(cl.TVACode__c).VAT__c ) / 100 ;
             }
        }    
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description Handle Before Insert - Update TVAAmount
     */
    public static void handleBeforeInsert(List<ContractLine__c> newCL){
        Set<Id> tvaCodeIds=new Set<Id>();
        for (ContractLine__c cl: newCL) { 
            tvaCodeIds.add(cl.TVACode__c);
        }
        updateCLMontantTVA(newCL , tvaCodeIds );
    }
 
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description Handle Before Insert - Update TVAAmount every time the record is updated
     * *******Update HT amount of the record that follow the one that was updated 
     */
    public static void handleBeforeUpdate(list<ContractLine__c> newCL, map<Id,ContractLine__c> oldCL){
        System.debug('handleBeforeUpdate to update cl amount ');
        Set<Id> clids=new Set<Id>();
        Set<Id> tvaCodeIds=new Set<Id>();
        Id milestoneRecordTypeId = EM009_ContractLine.MILESTONE_RECORDTYPE_ID;
        // TECH_IsTriggerActivated__c permet de savoir si le trigger a deja été appelé pour une LC 
        // pour eviter d'entrer dans une infinité des appels du meme trigger
        for (ContractLine__c cl: newCL) {     
         //   System.debug(' newCL '+cl.RecordType);       
            if( cl.HTAmount__c != oldCL.get(cl.Id).HTAmount__c && cl.TECH_IsTriggerActivated__c == false && cl.RecordTypeId==milestoneRecordTypeId){
                clids.add( cl.Id); 
            }else if(cl.TECH_IsTriggerActivated__c == true ){
                cl.TECH_IsTriggerActivated__c = false ; 
            }
            tvaCodeIds.add(cl.TVACode__c);
        }
        updateCLMontantTVA(newCL , tvaCodeIds );
        
        if(clids!=null && clids.size()>0){
            System.debug('clids to update ht amount'+clids);
            EM009_ContractLine.updateCLHTAmount(newCL );

        }
    }


    /**
         * @author D&A TECHNOLOGIES
         * @date Création 
         * @description Handle After Insert- insérer un jalon dont le montant = montat  RAS lorsque le contact
         *************** est avec RAS
     */
    public static void handleAfterInsert(list<ContractLine__c> newCL){
    /*    System.debug(' S016 Manage Milestone afterInsert');
        Set<Id> clIds=new Set<Id>();
        for (ContractLine__c cl: newCL) {  
                System.debug(' inside if');
                clIds.add(cl.Id);  
        }
        if(clIds!=null && clIds.size()>0){
            System.debug(' clIds '+clIds);
            EM009_ContractLine.addMileStoneWhenContractIsWithRAS(clIds);
        }*/
        }

}