/**
         * @author D&A TECHNOLOGIES
         * @date Création 
         * @description - Controlleur qui permet de générer des jalons 
     */
public with sharing class GenerateMileStoneController {

    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode qui retourne le jalon par Id
      * @param Id du jalon
      * @return ContractLine__c: Le jalon en question
    */
    @AuraEnabled()
    public static List<ContractLine__c> getMileStoneById( Id contractId){
        Set<Id> ids= new Set<Id>{contractId};
        return EM009_ContractLine.GetMileStonesByContractId(ids);
    }   

    /**
      * @author D&A TECHNOLOGIES
      * @date Création
      * @description methode qui retourne le jalon crées manuellement par Id
      * @param Id du jalon
      * @return ContractLine__c: Le jalon en question
    */
    @AuraEnabled()
    public static List<ContractLine__c> getManuallyCreatedMileStoneById( Id contractId){
        Set<Id> ids= new Set<Id>{contractId};
        return EM009_ContractLine.GetManuallyCreatedMileStonesByContractId(ids);
    }   

    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode qui retourne fieldSet de contract 
      * @param String le nom : de l'object ,  fieldSetName : le nom de l'ensemble des champs
      * @return fieldset in json format
    */

    @AuraEnabled
    public static String getFieldSet(String sObjectName, String fieldSetName) {
          String result = '';
          try{
              SObjectType objToken = Schema.getGlobalDescribe().get(sObjectName);
              Schema.DescribeSObjectResult d = objToken.getDescribe();
              Map<String, Schema.FieldSet> FsMap = d.fieldSets.getMap();
              system.debug('>>>>>>> FieldSet LWC  >>> ' + FsMap);
              if(FsMap.containsKey(fieldSetName))
  
                  for(Schema.FieldSetMember f : FsMap.get(fieldSetName).getFields()) {
                      if(result != ''){
                          result += ',';
                      }
                      System.debug('getLabel '+f.getLabel()+' --- fieldName '+f.getFieldPath() );
                      // The type  of the Name should be Url so that it will appear as an hyperlink
                      String jsonPart = '{';
                      if(f.getFieldPath()=='Name' || f.getFieldPath()=='PurchaseFamilyCode__c' || f.getFieldPath()=='CostCenter__c' || f.getFieldPath()=='Budget__c'){
                        //  make Name hyperlink 
                       
                        jsonPart += '"fieldName":"' + f.getFieldPath() + '",';
                        
                        jsonPart += '"label":"' + f.getLabel() + '",';
                        jsonPart += '"type":"url",';
                        // NameToDisplay is the value to display it's set in Js 
                        jsonPart += ' "typeAttributes": {"label": { "fieldName": "'+f.getFieldPath()+'ToDisplay" }, "target": "_blank"} ,';
                        jsonPart += '"cellAttributes" : {"class" : { "fieldName" : "customCssClass"}} , ';
                        jsonPart += '"sortable" : "true"';
                        jsonPart += '}';
                      }else{
                       
                        jsonPart += '"fieldName":"' + f.getFieldPath() + '",';
                        if(f.getType()==Schema.DisplayType.DATE){
                          // display date in french format
                          jsonPart += '"typeAttributes" :{ "month": "2-digit", "day": "2-digit" },';
                          jsonPart += '"type":"date-local",';
  
                        } else{
                          jsonPart += '"type":"' + (f.getType()) + '",';
  
                        }
                        jsonPart += '"label":"' + f.getLabel() + '",';
                        jsonPart += '"cellAttributes" : {"class" : { "fieldName" : "customCssClass"}} ,';
                        jsonPart += '"sortable" : "true"';
  
                        jsonPart += '}'; 
                      }
                      result += jsonPart;
              }
          }
          catch(Exception e){
              result += e.getLineNumber() + ' : ' + e.getMessage();
          }
          system.debug('>>>>>>> FieldSet LWC resultat  >>> ' +  '['+result+']');
  
          return '['+result+']';
      }


     @AuraEnabled
     public static List<ContractLine__c> GenerateMileStones(List<ContractLine__c> milestones  , date EndDate){
       Set<Id> ids=new Set<Id>();
       Set<Id> clIdSet=new Set<Id>();
       Set<Id> contractIds=new Set<Id>();
       Contract__c contract = new Contract__c();
       List<ContractLine__c> clList=new List<ContractLine__c>();
       System.debug(' milestones  '+milestones);
       for(ContractLine__c milestone:milestones){
         if( milestone.Recurrent__c==true){
           System.debug(' GenerateMileStones '+milestone.Recurrent__c);
          ids.add(milestone.Id);
          contractIds.add(milestone.Contract__c);
         }
       }

       if(ids.size()>0 && contractIds.size() >0 ){
        contract = EM008_Contract.getListByIds(contractIds)[0];     
         System.debug(' ids  '+ids);
         System.debug(' EndDate  '+EndDate);
         List<ContractLine__c> createdLC = SM016_ManageMileStones.CreateMileStoneVersion(ids, EndDate);

         
         if(createdLC != null && createdLC.size() > 0 && contract.WithRas__c==true && contract.RASAmount__c!=null){

          clList = EM009_ContractLine.getListByContractIds(new Set<Id>{contract.Id});
          for(ContractLine__c cl : clList){
            System.debug('=========createdLC'+cl.Budget__c);

            clIdSet.add(cl.Id);
          }
          if(clIdSet.size() > 0){
            EM009_ContractLine.addMileStoneWhenContractIsWithRAS(clIdSet);
          }
         }
           return createdLC;   
       }

        return null;

      
    }
    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode qui retourne le contrat  par Id
      * @param Id du contrat
      * @return Contract__c : le contrat
    */
    @AuraEnabled
    public static Contract__c getContractById (Id contractId){
      Set<Id> ids=new Set<Id>{contractId};
      return EM008_Contract.getListByIds(ids).size()>0 
      ? EM008_Contract.getListByIds(ids)[0]
      : null;
    }
    /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description Supprimer des jalons
      * @param Id du contrat
      * @return Contract__c : le contrat
    */
    @AuraEnabled
    public static void deleteExistingdMilestones (List<ContractLine__c> lcList){
      Set<Id> ids=new Set<Id>();
      for(ContractLine__c cl:lcList){
      //  if(cl.TECH_IsGenerated__c==true && cl.Status__c!='Envoyé') {
        if( cl.Status__c != EM009_ContractLine.STATUS_ENVOYE) {
          ids.add(cl.Id);
        }
      }
      if(ids!=null && ids.size()>0){
        EM009_ContractLine.deleteGeneratedMilestones(ids);
      }

    }
        /**
         * @author D&A TECHNOLOGIES
         * @date Création 
         * @description - compter le nombre  des jalons d'un contrat
         * @param Id - Contract Id 
         * @return Integer - le nombre des jalons 
     */
    @AuraEnabled 

    public static Integer countAllMilestones(Id contractIds ){
      Set<Id> ids= new Set<Id>{contractIds};
      return DM009_ContractLine.countAllMilestonesOfContractByContractId(ids);
   }

         /**
      * @author D&A TECHNOLOGIES
      * @date Création 
      * @description replace milestones
      * @param Set<Id> - ensemble des Id des contrats
      * @return void 
      */
      @AuraEnabled 
      public static List<ContractLine__c> replaceMilestones( List<ContractLine__c> milestones ,  date EndDate){
        System.debug(' replaceMilestones '+milestones);
        EM009_ContractLine.deleteExistingMilestones(milestones[0].Contract__c);
        return GenerateMileStones(milestones , EndDate);
      }

}