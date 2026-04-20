/**
    * @File Name        :  DM012_Invoice
    * @Description      :  Data Manager 012 : Gestion des requêtes sur l'objet Invoice__c.
    * @Author           :  D&A TECHNOLOGIES
    * @Group            :  Class
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
    public with sharing class DM012_Invoice {
        
        private static String CLASS_NAME = 'DM012_Invoice';
        
        private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Invoice__c');
        
   /**
    * @Description      :   This method returns list of invoices by invoices ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   invoiceIds => set of invoice Id(s)
    * @Return           :   List<Invoice__c> list of invoices
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
        public static List<Invoice__c> getListByIds(Set<Id> invoiceIds) {
            PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[invoiceIds] :' + invoiceIds);
            
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            
            if (invoiceIds != null && invoiceIds.size() > 0) {
                String fields = ALL_FIELDS;
                fields += ',Entity__r.Name,Entity__r.EntityCode__c';
                String soqlQuery = 'SELECT ' + fields + ' FROM Invoice__c WHERE Id IN :invoiceIds';
                invoiceList = new List<Invoice__c>((List<Invoice__c>)Database.query(soqlQuery));
            }
            
            PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + invoiceList);
            return invoiceList;
        }
        
   /**
    * @Description      :   This method returns filtered list of invoices by invoices ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   invoiceIds  => set of invoice Id(s)
    *                       filter      => String filter to apply on list Ex: Name = 'lorem epsom' AND Active__c = true
    * @Return           :   List<Invoice__c> filtered list of invoices
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
        public static List<Invoice__c> getListByIdsByFilter(Set<Id> invoiceIds, String filter){
            PAD.debugLogBegin(CLASS_NAME, 'getListByIdsByFilter', '[invoiceIds] :' + invoiceIds + ' [filter] :' + filter);
            
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            
            if (invoiceIds != null && invoiceIds.size() > 0) {
                String fields = ALL_FIELDS;
                String soqlQuery = 'SELECT ' + fields + ' FROM Invoice__c WHERE Id IN :invoiceIds';
                if(String.isNotBlank(filter) && String.isNotEmpty(filter) ){
                    soqlQuery += ' AND ' + filter;
                }
                invoiceList = new List<Invoice__c>((List<Invoice__c>)Database.query(soqlQuery));
            }
            
            PAD.debugLogEnd(CLASS_NAME, 'getListByIdsByFilter', '[RESULTS] :' + invoiceList);
            return invoiceList;
        }
        
  /**
    * @Description      :   This method returns all invoices filtered.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   filter      => String filter to apply on list Ex: Name = 'lorem epsom' AND Active__c = true
    * @Return           :   List<Invoice__c> filtered list of invoices
    * @Modification Log :
   
    * -------------------------------------------------------------------------------------
    **/
        public static List<Invoice__c> getAllByFilter(String filter){
            PAD.debugLogBegin(CLASS_NAME, 'getAllByFilter', '[filter] :' + filter);
            
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM Invoice__c';
            if(String.isNotBlank(filter) && String.isNotEmpty(filter) ){
                soqlQuery += ' WHERE ' + filter;
            }
            invoiceList = new List<Invoice__c>((List<Invoice__c>)Database.query(soqlQuery));
            
            PAD.debugLogEnd(CLASS_NAME, 'getAllByFilter', '[RESULTS] :' + invoiceList);
            return invoiceList;
        }
        
  /**
    * @Description      :   This method returns invoices with lines.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   invoiceIds      => Set of invoice Id(s)
    * @Return           :   List<Invoice__c> list of invoices with there lines stored in invoice.InvoiceLines__r list
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
        public static List<Invoice__c> getListWithInvoiceLinesByIds(Set<Id> invoiceIds) {
            PAD.debugLogBegin(CLASS_NAME, 'getInvoicesWithLines', '[invoiceIds] :' + invoiceIds);
            
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            
            if (invoiceIds != null && invoiceIds.size() > 0) {
                String fields = ALL_FIELDS;
                String soqlQuery = 'SELECT ' + fields + ' , (select ' + DM016_InvoiceLine.ALL_FIELDS + ' from InvoiceLines__r) from Invoice__c WHERE Id in :invoiceIds';
                invoiceList = new List<Invoice__c>((List<Invoice__c>)Database.query(soqlQuery));
            }
            PAD.debugLogEnd(CLASS_NAME, 'getInvoicesWithLines', '[RESULTS] :' + invoiceList);
            return invoiceList;
        }
        
   /**
    * @author        : D&A TECHNOLOGIES
    * @date          : Création 
    * @description   : methode qui la liste des factures associées à un contrat , et aux versions du contrat
    * @param Set<Id> : ensemble des Id des contrats
    * @return        :liste des factures
    */
        public static List<Invoice__c> getInvoicesofContract(Set<Id> recordIds){
            if(recordIds != null){
                List<Contract__c> lstContract=DM008_Contract.geVersionListByIds(recordIds);
                
                Set<Id> idsContract=new Set<Id>();
                for( Contract__c contrat:lstContract){
                    idsContract.add(contrat.Id);
                }
                // replace 'PaymentMethod__c' field in 'ALL_FIELDS'  in order to get values and not Developper Name
                String fields = ObjectUtils.ReplaceFieldInAllFieldStringWithFunction(ALL_FIELDS, 'PaymentMethod__c', 'ToLabel');
                System.debug('888 fields'+fields);
                String soqlQuery= 'SELECT  Contract__r.Name , Contract__r.ContractVersionNumber__c , Supplier__r.Name ,  RecordType.Name ,'+fields
                    +' from Invoice__c where Contract__c IN :idsContract ORDER BY CreatedDate , Contract__r.ContractVersionNumber__c DESC';        
                
                List<Invoice__c > invoicesList = new List<Invoice__c>((List<Invoice__c >)Database.query(soqlQuery));
                if( invoicesList != null && !invoicesList.isEmpty())
                    return invoicesList;  
            }
            return null; 
        }
        
        
        /**
    * @author         : D&A TECHNOLOGIES
    * @date Création  : 
    * @description    :  methode qui retourne le nombre total des versions du contrat 
    * @param Set<Id>  :  ensemble des Id des contrats
    * @return         :le nombre  des contrat 
    */
        public static Integer countContractInvoices(Set<Id> recordIds){
            return getInvoicesofContract(recordIds)!=null ?
                getInvoicesofContract(recordIds).size() : 
            0;        
        }
        
    /**
     * @author         : D&A TECHNOLOGIES
     * @date Création  : 
     * @description    :  This method gets invoices With Lines 
     * @param String   :  soql filter after " WHERE " 
     * @return         : list des factures
     */
    public static List<Invoice__c> getListWithLinesByFilters(String filter){
        PAD.debugLogBegin(CLASS_NAME, 'getListWithLinesByFilters', '[Filters] : '+filter);
        List<Invoice__c> invList = new List<Invoice__c>();
        if( filter != null && filter != '' ){
            String invoiceLine_AllFields = DM000_sObjectDescriber.constructFieldListForQueryFrom('InvoiceLine__c');
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ','+
                'Supplier__r.Gender__c,Supplier__r.Name,Supplier__r.OtherName__c,Supplier__r.BillingStreet,Supplier__r.BillingCity,'+
                'Supplier__r.BillingPostalCode,Supplier__r.Country__c,Supplier__r.Billingstate,Supplier__r.IBANCode__c,Supplier__r.RecordTypeId,Supplier__r.BillingCountryCode__c,'+
                'Supplier__r.BankKey__c,Supplier__r.ControlKey__c,Supplier__r.AccountNumber__c,Supplier__r.SupplierNumber__c,'+
                'Supplier__r.FiscalIdentifier__c,Supplier__r.PatentNumber__c,Supplier__r.RC__c,Supplier__r.BankCountry__c,'+
                'Entity__r.CurrencyIsoCode,Entity__r.EntityCode__c,' + 
                '(SELECT ' + invoiceLine_AllFields + ',AssetCode__r.immoCode__c,CostCenter__r.CostCenterCode__c,'+
                  'TVACode__r.VATCodeNumber__c,PurchaseFamilyCode__r.GeneralLedger__c,TVACode__r.AutoLiquidation__c,TVACode__r.Reclaimable__c,TVACode__r.GLAccount__c '+
                ' FROM InvoiceLines__r)'+
                ' FROM Invoice__c WHERE ' + filter;
            invList = new List<Invoice__c>((List<Invoice__c>)Database.query(soqlQuery));
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListWithLinesByFilters', '[RESULTS] :' + invList);
        return invList;
    }
        
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification 
    * @description get total amount of ttc 
    */
        public static Decimal getTotalAmountTTC(Id recordId){
            Decimal totalTTC=0;
            Invoice__c invoice= [SELECT TotalAmountTTC__c FROM  Invoice__c where Id =:recordId ];
            
            return invoice.TotalAmountTTC__c ;       
        }

        
    /**
     * @author        : D&A TECHNOLOGIES
     * @date          : Création
     * @description   : methode qui donne la liste des factures validée ou en cours de validation associées à un BC
     * @param Set<Id> : ensemble des Id des BC
     * @return        :liste des factures
     */
    public static List<Invoice__c> getFiltredInvoicesOfBC(Set<Id> recordIds){
        if(recordIds != null){
            List<Invoice__c > invoicesList = [SELECT Id,OrderForm__c,TotalAmountTTC__c FROM Invoice__c WHERE OrderForm__c IN :recordIds 
                                                AND Status__c IN (:EM012_Invoice.STATUS_VALIDEE , :EM012_Invoice.STATUS_EN_COURS_VALIDATION) ];
            if( invoicesList != null && invoicesList.size()>0) {
                return invoicesList;  
            }
        }
        return null; 
    }  
    
    /**
     * @author        : D&A TECHNOLOGIES
     * @date          : Création 
     * @description   : methode qui donne la liste des factures base BC fitrée
     * @param Set<Id> : ensemble des Id des BC
     * @param String : filter
     * @return        :liste des factures
     */
    public static List<Invoice__c> getFiltredBCInvoices(Set<Id> recordIds,String filter){
        List<Invoice__c> invoicesList = new List<Invoice__c>();
        if(recordIds != null){
            String soqlQuery= 'SELECT Id,OrderForm__c,TECH_StatusSentToSAP__c,TotalAmountTTC__c '+
                              'FROM Invoice__c WHERE OrderForm__c IN :recordIds ';
            if(filter != null && filter != ''){
                soqlQuery += 'AND '+filter;
            }        
            
            invoicesList = new List<Invoice__c>((List<Invoice__c >)Database.query(soqlQuery));
            if( invoicesList != null && !invoicesList.isEmpty())
                return invoicesList;  
        }
        return invoicesList; 
    }
}