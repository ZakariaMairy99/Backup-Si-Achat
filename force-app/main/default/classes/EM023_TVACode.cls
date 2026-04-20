/**
* @author D&A TECHNOLOGIES
* @date Création 
* @description EM pour l'objet VATCode__c
*/
public with sharing class EM023_TVACode {
    
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @description permet d'avoir unr list de VATCode__c en passant en ensemble des ids
*/
    public static List<VATCode__c> getListById(Set<Id> codeIds){
        return DM023_TVACode.getListById(codeIds);
    }
    /**
* @author D&A TECHNOLOGIES
* @date Création 
* @description get default VATCode by name
*/
    public static List<VATCode__c> getDefaultVATCode( List<String> entityCountryList  ,Set<Id>  entities){
        return DM023_TVACode.getDefaultVATCode(entityCountryList , entities);
    }
   
    
    
}