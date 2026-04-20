/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description WR002_GetSfdcError is a wrapper class for SfdcError__c
 */
public with sharing class WR002_GetSfdcError {
    
    @AuraEnabled
    public Id recordId {get; set;}

    @AuraEnabled
    public String action {get; set;}

    @AuraEnabled
    public String className {get; set;}  
    
    @AuraEnabled
    public String msgError {get; set;}  
    
}