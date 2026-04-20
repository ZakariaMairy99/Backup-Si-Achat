/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description  Controlleur qui sert à obtenir les versions d'un contrat
*/
public with sharing class LwcLightningDataTableController {


    
      /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description qui retourne la liste des versions d'un contrat
    * @param record Id of the current contract
    * @return List Of versions of contract
    */
    @AuraEnabled 
    public static List<SObject> getRecords(Id recordId , String objectName) {

      Set<Id> ids =new Set<Id>{recordId};
      List<SObject> result= new List<SObject>();
      if(objectName.equals('Contract__c'))
        result= EM008_Contract.geVersionListByIds(ids);
      else if(objectName.equals('Invoice__c')) 
        result=  EM012_Invoice.getInvoicesofContract(ids);
      return result;  
   
  }

     
      /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description methode qui retourne le nombre total des versions du contrat 
    * @param record Id of the current contract
    * @return le nombre  des contrat 
    */
  @AuraEnabled(cacheable = true) 
  public static Integer countRecords(Id recordId , String objectName) {
      Set<Id> ids =new Set<Id>{recordId};
      Integer result=0;
      if(objectName.equals('Contract__c'))
        result= EM008_Contract.countVersionByIds(ids);
      else if(objectName.equals('Invoice__c')) 
        result= EM012_Invoice.countContractInvoices(ids);
      return result;  
      
  }

    /**
      * @author D&A TECHNOLOGIES
      * @date Création 22/07/2020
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
                    if(f.getFieldPath()=='Name'){
                      //  make Name hyperlink 
                     
                      jsonPart += '"fieldName":"' + f.getFieldPath() + '",';
                      
                      jsonPart += '"label":"' + f.getLabel() + '",';
                      jsonPart += '"type":"url",';
                      // NameToDisplay is the value to display it's set in Js 
                      jsonPart += ' "typeAttributes": {"label": { "fieldName": "NameToDisplay" }, "target": "_blank"} ,';
                      jsonPart += '"cellAttributes" : {"class" : { "fieldName" : "customCssClass"}},';
                      jsonPart += '"sortable" : "true"';
                      jsonPart += '}';
                    }else{
                     
                      jsonPart += '"fieldName":"' + f.getFieldPath() + '",';
                      if(f.getType()==Schema.DisplayType.DATE){
                        // display date in french format
                        jsonPart += '"typeAttributes" :{ "month": "2-digit", "day": "2-digit" },';
                        jsonPart += '"type":"date-local",';

                      } else if(f.getType()==Schema.DisplayType.DATETIME){
                        // display date in french format
                        jsonPart += '"typeAttributes" :{ "month": "2-digit", "day": "2-digit" },';
                        jsonPart += '"type":"date-local",';

                      }else{
                        jsonPart += '"type":"' + (f.getType()) + '",';

                      }
                      jsonPart += '"label":"' + f.getLabel() + '",';
                      jsonPart += '"cellAttributes" : {"class" : { "fieldName" : "customCssClass"}},';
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
}