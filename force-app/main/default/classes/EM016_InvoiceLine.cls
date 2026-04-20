public with sharing class EM016_InvoiceLine {
    private final static String CLASS_NAME = 'DM016_InvoiceLine';
    
    public  final static String SOBJECT_API_NAME  = 'InvoiceLine__c';

    public final static String INVOICE_LINE_AVANCE_RECORD_TYPE_DEV_NAME				= 'InvoiceLineAvance';
    public final static String INVOICE_LINE_AVOIR_RECORD_TYPE_DEV_NAME 				= 'InvoiceLineAvoir';
    public final static String INVOICE_LINE_BASE_ORDER_FORM_RECORD_TYPE_DEV_NAME	= 'InvoiceLineBaseOrderForm';
    public final static String INVOICE_LINE_BASE_CONTRACT_TYPE_DEV_NAME				= 'InvoiceLineBaseContract';
    public final static String INVOICE_LINE_BASE_CONTRACT_DECOMPTE_TYPE_DEV_NAME	= 'InvoiceLineBaseContractDecompte';
    public final static String INVOICE_LINE_CAISSE_TYPE_DEV_NAME					= 'InvoiceLineCaisse';
    public final static String INVOICE_LINE_NO_PO_TYPE_DEV_NAME						= 'InvoiceLineNoPO';
    public final static String INVOICE_LINE_REGLEMENT_TYPE_DEV_NAME					= 'InvoiceLineReglement';
    
    public final static String INVOICE_LINE_TYPE_AVANCE 	= 'Avance';
    public final static String INVOICE_LINE_TYPE_RG 		= 'Retenue de garantie';
    public final static String INVOICE_LINE_TYPE_DECOMPTE 	= 'Décompte';

    public final static String RT_LINE_NO_PO_TYPE = ObjectUtils.recordTypeIdByDevName( 'InvoiceLine__c', 'InvoiceLineNoPO' );


    public static AggregateResult[] getTotalAmountOfPurchasingLineByInvoices(Set<Id> invoiceIds){
        return DM016_InvoiceLine.getTotalAmountOfPurchasingLineByInvoices(invoiceIds);
    }
    
    public static AggregateResult[] getTotalAmountOfContractLineByInvoices(Set<Id> invoiceIds){
        return DM016_InvoiceLine.getTotalAmountOfContractLineByInvoices(invoiceIds);
    }
    
    public static AggregateResult[] getTotalAmountOfOrderFormByInvoices(Set<Id> invoiceIds){
        return DM016_InvoiceLine.getTotalAmountOfOrderFormByInvoices(invoiceIds);
        
    }
    
    public static List<InvoiceLine__c> getListNoGeneratedLinesWithInvoicesIds(Set<Id> invoiceIds){        
        PAD.debugLogBegin(CLASS_NAME, 'getListNoGeneratedLinesWithInvoicesIds', '[invoiceIds] :' + invoiceIds);
        
        List<InvoiceLine__c> polList = DM016_InvoiceLine.getListNoGeneratedLinesWithInvoicesIds(invoiceIds);

        PAD.debugLogEnd(CLASS_NAME, 'getListNoGeneratedLinesWithInvoicesIds', '[RESULTS] :' + polList);
        return polList;    
    }
    
    /**
    * @author Hamza CHAOUI
    * @date Création 
    * @description 
    */
    public static List<InvoiceLine__c> getListByInvoiceIds(Set<Id> invoiceId){                                            
        return DM016_InvoiceLine.getListByInvoiceIds(invoiceId);
    }
    
    public static List<InvoiceLine__c> getListByIds(Set<Id> invoiceLineIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[invoiceLineIds] :' + invoiceLineIds);
        
        List<InvoiceLine__c> invoiceLines = DM016_InvoiceLine.getListByIds(invoiceLineIds);

        PAD.debugLogEnd(CLASS_NAME, 'getListByPoIds', '[RESULTS] :' + invoiceLines);
        return invoiceLines;
    }

    /**
    * @author D&A TECHNOLOGIES
    * @date Création 12/10/2020
    * @description get list of invoice lines by contract lines Ids 
    */
    public static List<InvoiceLine__c> getListByContractLineId(Set<Id> ContractLineIds){
        
      return DM016_InvoiceLine.getListByContractLineId(ContractLineids);      
    }
    
}