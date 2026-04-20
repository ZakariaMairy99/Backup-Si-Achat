/**
* @File Name        :  BlacklisteController
* @Description      :  Blackliste fournisseur en cas d'un fournisseur approuve.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public  with sharing  class BlacklisteController {
    @AuraEnabled
    public static boolean  AccountBlackliste(Id recordId) {
        System.debug('tessssssst');
        SObject account = DM000_sObjectDescriber.getobjectRolledBacked(recordId);
     if(account.get('Status__c')==EM001_Account.STATUS_VALIDE){
            account.put('Status__c',EM001_Account.STATUS_BLACKLISTE);
           // account.put('TECH_ApprovalsID__c','');
           // account.put('TECH_ApprovalProcessSteps__c','');
         System.debug('account.get 1'+account.get('Status__c'));   
         ObjectUtils.updateByPassingValidation(account);
            System.debug('account.get 2'+account.get('Status__c'));
            
            return true ;}
        
        
        else{ return false ;}  
    }
     @AuraEnabled
    public static void AccountBloquer(Id recordId) {
        try{
            SObject account = DM000_sObjectDescriber.getobjectRolledBacked(recordId);
            if(account.get('Status__c')==EM001_Account.STATUS_VALIDE){
                account.put('Status__c',EM001_Account.STATUS_BLOQUE);
                ObjectUtils.updateByPassingValidation(account);
            } 
        }
        catch(Exception e){
            throw new AuraHandledException('Une erreur s\'est produite: '
            + e.getLineNumber() + ' : ' + e.getMessage());
        }
    }
   @AuraEnabled
    public static void  AccountDebloquer(Id recordId) {
        System.debug('tessssssst');
        SObject account = DM000_sObjectDescriber.getobjectRolledBacked(recordId);
        try{
     if(account.get('Status__c')==EM001_Account.STATUS_BLOQUE){
            account.put('Status__c',EM001_Account.STATUS_VALIDE);
           // account.put('TECH_ApprovalsID__c','');
           // account.put('TECH_ApprovalProcessSteps__c','');
            ObjectUtils.updateByPassingValidation(account);
            System.debug('account.get'+account.get('Status__c'));
            }
        }catch(Exception e){
                throw new AuraHandledException('Une erreur s\'est produite: '
                + e.getLineNumber() + ' : ' + e.getMessage());
            }
    }}