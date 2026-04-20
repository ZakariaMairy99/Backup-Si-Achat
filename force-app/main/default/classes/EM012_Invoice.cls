/**
* @File Name        :  EM012_Invoice
* @Description      :  Entity Manager 012 : Gestion de l'objet Invoice__c.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class EM012_Invoice {
    
    private final static String CLASS_NAME        = 'EM012_Invoice';
    public  final static String SOBJECT_API_NAME  = 'Invoice__c';
    
    public final static String RT_InvoiceNoPo = ObjectUtils.recordTypeIdByDevName( 'Invoice__c', 'InvoiceNoPo' );//Invoice no Po
    public final static String RT_BasicInvoiceOrderForm = ObjectUtils.recordTypeIdByDevName( 'Invoice__c', 'BasicInvoiceOrderForm' );//Invoice base BC
    public final static String RT_Avoir = ObjectUtils.recordTypeIdByDevName( 'Invoice__c', 'Avoir' );//Avoir
    public final static String RT_ContractBaseInvoice = ObjectUtils.recordTypeIdByDevName('Invoice__c', 'ContractBaseInvoice');
    public final static String RT_Caisse = ObjectUtils.recordTypeIdByDevName('Invoice__c', 'FactureCaisse');
    public final static String RT_Avance = ObjectUtils.recordTypeIdByDevName('Invoice__c', 'Avance');
    
    public  final static String STATUS_API_NAME   = 'Status__c';
    public final static String STATUS_SCANNED = 'Scannée';
    public final static String STATUS_INDEXED = 'Indexée';
    public final static String STATUS_VALIDEE = 'Validé(e)';
    public final static String STATUS_EN_COURS_CREATION = 'En cours de création';
    public final static String STATUS_EN_COURS_VALIDATION = 'En cours de validation';
    public final static String STATUS_REJECTED = 'Rejeté(e)';
    
    
    public final static String SCAN_INVOICE_RECORD_TYPE_DEV_NAME            = 'InvoiceScan';
    public final static String BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME   = 'ContractBaseInvoice';
    public final static String AVOIR_INVOICE_RECORD_TYPE_DEV_NAME           = 'Avoir';
    public final static String BASE_ORDER_FORM_INVOICE_RECORD_TYPE_DEV_NAME = 'BasicInvoiceOrderForm';
    public final static String NO_PO_INVOICE_RECORD_TYPE_DEV_NAME           = 'InvoiceNoPo';
    public final static String CAISSE_INVOICE_RECORD_TYPE_DEV_NAME          = 'FactureCaisse';
    public final static String AVANCE_INVOICE_RECORD_TYPE_DEV_NAME          = 'Avance';
    
    public final static String STATUS_SAP_WAIT_RECEPTION='En attente de réception';
    public final static String STATUS_SAP_TO_SEND='À envoyer à SAP';
    public final static String STATUS_SAP_SENDED='Envoyer à SAP';
    
    public final static String VIRMENT_PAYMENTMETHOD='V';
    public final static String CAISSE_PAYMENTMETHOD='A';
    public final static String PAIEMENT_METHODE_CHECK = 'C';

    public final static String IMMEDIAT_PAYMENTCONDITION='0001';
    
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
        
        List<Invoice__c> invoiceList = DM012_Invoice.getListByIds(invoiceIds);
        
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
        
        List<Invoice__c> invoiceList = DM012_Invoice.getListByIdsByFilter(invoiceIds, filter);
        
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
        
        List<Invoice__c> invoiceList = DM012_Invoice.getAllByFilter(filter);
        
        PAD.debugLogEnd(CLASS_NAME, 'getAllByFilter', '[RESULTS] :' + invoiceList);
        return invoiceList;
    }
    
    /**
    * @Description      :   This method returns map invoices with lines.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   invoiceIds      => Set of invoice Id(s)
    * @Return           :   Map<Id, List<InvoiceLine__c>> map of invoices with there lines stored in invoice.InvoiceLines__r list
    * @Modification Log :

    * -------------------------------------------------------------------------------------
    **/
    public static Map<Id, List<InvoiceLine__c>> getMapInvoicesWithInvoiceLinesByIds(Set<Id> invoiceIds){
        PAD.debugLogBegin(CLASS_NAME, 'getMapInvoicesWithInvoiceLines', '[invoiceIds] : ' + invoiceIds);

        Map<Id, List<InvoiceLine__c>> mapInvoiceWithLines = new Map<Id, List<InvoiceLine__c>>();

        List<Invoice__c> listInvoice = DM012_Invoice.getListWithInvoiceLinesByIds(invoiceIds);
        for (Invoice__c invoice : listInvoice) {
            mapInvoiceWithLines.put(invoice.Id, invoice.InvoiceLines__r);
        }

        PAD.debugLogEnd(CLASS_NAME, 'getMapInvoicesWithInvoiceLines', '[RESULT] : ' + mapInvoiceWithLines);
        return mapInvoiceWithLines;
    }
    
    /**
    * @Description      :   This method returns recordTypeId of an invoice base on relatedToInvoice (Contract__c,OrderForm__c,Invoice__c,NoPO).
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   relatedToId      => filled lookup Id entered by user
    * @Return           :   String : recordTypeId
    * @Modification Log :

    * -------------------------------------------------------------------------------------
    **/
    public static String getRecordTypeIdByInvoiceRelatedToId(String relatedToId){
        PAD.debugLogBegin(CLASS_NAME, 'getRecordTypeIdByRelatedToId', '[relatedToId] :' + relatedToId);
        
        String recordTypeId = '';
        if(relatedToId == ''){//No PO invoice
            recordTypeId = ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME, NO_PO_INVOICE_RECORD_TYPE_DEV_NAME);
        }else{
            String sOBjectAPIName = ObjectUtils.getObjectApiNameById(relatedToId);
            switch on sOBjectAPIName {
                when 'Contract__c' {
                    recordTypeId = ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME, BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME);
                }
                when 'OrderForm__c' {
                    recordTypeId = ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME, BASE_ORDER_FORM_INVOICE_RECORD_TYPE_DEV_NAME);
                }
                when 'Invoice__c' {
                    recordTypeId = ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME, AVOIR_INVOICE_RECORD_TYPE_DEV_NAME);
                }
                when else {
                    recordTypeId = ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME, NO_PO_INVOICE_RECORD_TYPE_DEV_NAME);
                }
            }
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getRecordTypeIdByRelatedToId', '[RESULTS] :' + recordTypeId);
        return recordTypeId;
    }
    
    /**
    * @Description      :   This method gets lines from orderForm and store them in invoice lines
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   invoiceId      => invoice Id that will receive lines
    *                   :   fromId         => orderForm Id to get lines from
    * @Return           :   List<InvoiceLine__c> : attached lines
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
    public static List<InvoiceLine__c> attachLinesFromOrderForm(Id invoiceId, Id fromId){
        PAD.debugLogBegin(CLASS_NAME, 'attachLinesFromOrderForm', '[invoiceId] :' + invoiceId + ' [fromId] :' + fromId);
        
        List<InvoiceLine__c> listInvoiceLines = new List<InvoiceLine__c>();
        List<PurchasingLine__c> orderFormLines = EM004_PurchasingLine.getListByBCIds(new Set<Id>{fromId});
        String lineRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM016_InvoiceLine.SOBJECT_API_NAME, EM016_InvoiceLine.INVOICE_LINE_BASE_ORDER_FORM_RECORD_TYPE_DEV_NAME);
        for (PurchasingLine__c purshasingLine : orderFormLines) {
            InvoiceLine__c invoiceLine = new InvoiceLine__c(
                RecordTypeId				= lineRecordTypeId,
                PurchasingLine__c      		= purshasingLine.Id,
                PurchaseFamilyCode__c  		= purshasingLine.PurchaseFamilyCode__c,
                TVACode__c             		= purshasingLine.TVACode__c,
                FullDescription__c     		= purshasingLine.FullDescription__c,
                CurrencyIsoCode        		= purshasingLine.CurrencyIsoCode,
                Invoice__c             		= invoiceId,
                //VATAmount__c           		= purshasingLine.VATAmount__c,
                UnitPriceHT__c         		= 0,
                Quantity__c            		= 0,
                VATAmount__c				= 0,
                UnitOfMeasure__c       		= purshasingLine.UnitOfMeasure__c,
                ProductName__c         		= purshasingLine.ProductName__c,
                CostCenter__c          		= purshasingLine.CostCenter__c,
                TTCAmmountReceived__c  		= purshasingLine.TTcAmmountReceived__c,
                TTCAmountInvoiced__c    	= purshasingLine.TTCAmountInvoiced__c,
                TTCAmountNotInvoiced__c		= purshasingLine.TTCAmountNotInvoiced__c,
                Entity__c					= purshasingLine.Entity__c,
                Budget__c					= purshasingLine.Budget__c,
                AssetCode__c                = purshasingLine.AssetCode__c,
                TECH_AutoGeneratedLine__c 	= true
            );
            listInvoiceLines.add(invoiceLine);
        }
        if(listInvoiceLines.size()>0)
            insert listInvoiceLines;
        
        PAD.debugLogEnd(CLASS_NAME, 'attachLinesFromOrderForm', '[RESULTS] :' + listInvoiceLines);
        return listInvoiceLines;
    }
    
    /**
    * @Description      :   This method gets lines from contract and store them in invoice lines
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   invoiceId      => invoice Id that will receive lines
    *                   :   fromId         => contract Id to get lines from
    * @Return           :   List<InvoiceLine__c> : attached lines
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
    public static List<InvoiceLine__c> attachLinesFromContract(Id invoiceId, Id fromId){
        PAD.debugLogBegin(CLASS_NAME, 'attachLinesFromContract', '[invoiceId] :' + invoiceId + ' [fromId] :' + fromId);
        
        List<InvoiceLine__c> listInvoiceLines = new List<InvoiceLine__c>();
        List<ContractLine__c> contractLines = EM009_ContractLine.getListByContractIds(new Set<Id>{fromId});
        if(contractLines != null){
            String lineRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM016_InvoiceLine.SOBJECT_API_NAME, EM016_InvoiceLine.INVOICE_LINE_BASE_CONTRACT_TYPE_DEV_NAME);
            for (ContractLine__c contractLine : contractLines) {
                InvoiceLine__c invoiceLine 	= new InvoiceLine__c(
                    ProductName__c         		= contractLine.CompleteDescription__c,
                    RecordTypeId				= lineRecordTypeId,
                    ContractLine__c        		= contractLine.Id,
                    PurchaseFamilyCode__c  		= contractLine.PurchaseFamilyCode__c,
                    TVACode__c             		= contractLine.TVACode__c,
                    FullDescription__c     		= contractLine.CompleteDescription__c,//Not same
                    CurrencyIsoCode        		= contractLine.CurrencyIsoCode,
                    Invoice__c             		= invoiceId,
                    //VATAmount__c           		= contractLine.TVAAmount__c,//Not same
                    UnitPriceHT__c         		= 0,
                    Quantity__c            		= 0,
                    VATAmount__c				= 0,
                    //UnitOfMeasure__c       	= contractLine.UnitOfMeasure__c,
                    //ProductName__c         		= contractLine.CompleteDescription__c,
                    CostCenter__c          		= contractLine.CostCenter__c,
                    //TTCAmmountReceived__c  	= contractLine.TTcAmmountReceived__c
                    //
                    TTCAmountInvoiced__c    	= contractLine.TTCAmountInvoiced__c,
                    TTCAmountNotInvoiced__c		= contractLine.TTCAmountNotInvoiced__c,
                    Entity__c					= contractLine.Entity__c,
                    Budget__c					= contractLine.Budget__c,
                    AssetCode__c                = contractLine.AssetNumber__c,
                    TECH_AutoGeneratedLine__c 	= true
                );
                listInvoiceLines.add(invoiceLine);
            }
            if(listInvoiceLines.size()>0)
                insert listInvoiceLines;
        }
        PAD.debugLogEnd(CLASS_NAME, 'attachLinesFromContract', '[RESULTS] :' + listInvoiceLines);
        return listInvoiceLines;
    }
    
    /**
    * @Description      :   This method gets lines from invoice and store them in invoice (Avoir)
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   invoiceId      => invoice Id that will receive lines
    *                   :   fromId         => invoice id to get lines from
    * @Return           :   List<InvoiceLine__c> : attached lines
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
    public static List<InvoiceLine__c> attachLinesFromInvoice(Id invoiceId, Id fromId){
        PAD.debugLogBegin(CLASS_NAME, 'attachLinesFromContract', '[invoiceId] :' + invoiceId + ' [fromId] :' + fromId);
        
        Map<Id,List<InvoiceLine__c>> mapInvoicesWithLines = getMapInvoicesWithInvoiceLinesByIds(new Set<Id>{fromId});
        List<InvoiceLine__c> invoiceLines = mapInvoicesWithLines.get(fromId);
        if(invoiceLines != null){
            String lineRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM016_InvoiceLine.SOBJECT_API_NAME, EM016_InvoiceLine.INVOICE_LINE_AVOIR_RECORD_TYPE_DEV_NAME);
            for (InvoiceLine__c invoiceLine : invoiceLines) {
                invoiceLine.RecordTypeId				= lineRecordTypeId;
                invoiceLine.Id							= NULL;
                invoiceLine.Invoice__c					= invoiceId;
                invoiceLine.UnitPriceHT__c				= 0;
                invoiceLine.Quantity__c					= 0;
                invoiceLine.VATAmount__c				= 0;
                invoiceLine.TECH_AutoGeneratedLine__c 	= true;
            }
            if(invoiceLines.size() > 0)
                insert invoiceLines;
        }
        PAD.debugLogEnd(CLASS_NAME, 'attachLinesFromContract', '[RESULTS] :' + invoiceLines);
        return invoiceLines;
    }
    
    /**
    * @author        : D&A TECHNOLOGIES
    * @date          : Création 
    * @description   : methode qui la liste des factures associées à un contrat , et aux versions du contrat
    * @param Set<Id> : ensemble des Id des contrats
    * @return        :liste des factures
    */
    public static List<Invoice__c> getInvoicesofContract(Set<Id> recordIds){
    return DM012_Invoice.getInvoicesofContract(recordIds);
    }
    
    /**
    * @author         : D&A TECHNOLOGIES
    * @date Création  : 
    * @description    :  methode qui retourne le nombre total des versions du contrat 
    * @param Set<Id>  :  ensemble des Id des contrats
    * @return         :le nombre  des contrat 
    */
    public static Integer countContractInvoices(Set<Id> recordIds){
        return DM012_Invoice.countContractInvoices(recordIds);
    }
    
    /**
     * @author         : D&A TECHNOLOGIES
     * @date Création  : 
     * @description    :  This method gets invoices With Lines 
     * @param String   :  soql filter after " WHERE " 
     * @return         : le nombre  des contrat 
     */
    public static List<Invoice__c> getListWithLinesByFilters(String filter){
        return DM012_Invoice.getListWithLinesByFilters(filter);
    }
    
    /**
    * @author D&A TECHNOLOGIES
    * @date Création
    * @date Modification 
    * @description get total amount of ttc 
    */
    public static Decimal getTotalAmountTTC(Id recordId){
        return DM012_Invoice.getTotalAmountTTC(recordId);
    }
    
    /**
    * @author  D&A TECHNOLOGIES
    * @date Création 
    * @description   
    * @params  Map<Id , Integer >  AssetCodeId , QuantiteInvoiced
    */
    public static Map<Id , Integer > getAssetCodeInvoicedQuantityMapByInvoiceIds (Set<Id> invIds){                                            
        Map<Id , Integer > assetCodeIdWithInvoicedQunatityMap = new  Map<Id , Integer >();
        Map<Id, List<InvoiceLine__c>> AssetcodeWithInvLineMap = new Map<Id, List<InvoiceLine__c>>();
        List<InvoiceLine__c> invLines = DM016_InvoiceLine.getListByInvoiceIds(invIds);
        System.debug('invLines '+invLines);
        for (InvoiceLine__c invLine : invLines) {
            if (AssetcodeWithInvLineMap.get(invLine.AssetCode__c) != null) {
                AssetcodeWithInvLineMap.get(invLine.AssetCode__c).add(invLine);
            } else { if(invLine.AssetCode__c != null){
                AssetcodeWithInvLineMap.put( invLine.AssetCode__c,new List<InvoiceLine__c>{ invLine } );
            }
            }
        }
        System.debug('AssetcodeWithInvLineMap'+AssetcodeWithInvLineMap);

        if(!AssetcodeWithInvLineMap.isEmpty()){
            for (Id key : AssetcodeWithInvLineMap.keySet()) {
                List<InvoiceLine__c> ligneFactures = AssetcodeWithInvLineMap.get(key);
                Integer totalQuantity = 0;

                for(InvoiceLine__c ligneFacture : ligneFactures){
                    totalQuantity += (Integer)ligneFacture.Quantity__c;
                }
                assetCodeIdWithInvoicedQunatityMap.put(key, totalQuantity);
            }
        }

        return assetCodeIdWithInvoicedQunatityMap;
    }

    /**
     * @author        : D&A TECHNOLOGIES
     * @date          : Création 
     * @description   : methode qui donne la liste des factures validée ou en cours de validation associées à un BC
     * @param Set<Id> : ensemble des Id des BC
     * @return        :liste des factures
     */
    public static List<Invoice__c> getFiltredInvoicesOfBC(Set<Id> recordIds){
        return DM012_Invoice.getFiltredInvoicesOfBC(recordIds);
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
        return DM012_Invoice.getFiltredBCInvoices(recordIds,filter);
    }
}