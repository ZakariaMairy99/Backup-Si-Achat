/**
 * @File Name        :  SM005_InvoiceTriggerHandler
 * @Description      :  Service manager 005 (Handler) for Invoice trigger.
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Class
 * @Modification Log :
 * -------------------------------------------------------------------------------------
 **/
public with sharing class SM005_InvoiceTriggerHandler {

    private final static String CLASS_NAME = 'SM005_InvoiceTriggerHandler';

    /**
     * @Description      :   global function for after update trigger of PurchaseOrder.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   newInvoices	=> new invoices
     * 					:   oldMap	=> old invoices
     * @Return           :   void
     * @Modification Log :
    
     * -------------------------------------------------------------------------------------
     **/
    public static void handleAfterUpdate(list<Invoice__c> newInvoices, map<Id,Invoice__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'handleAfterUpdate', '[newInvoices] :' + newInvoices + ' [oldMap] :' + oldMap);
        Map<Id,Invoice__c> invoiceToAddBudget = new Map<Id,Invoice__c>();
        Map<Id,Invoice__c> avoirInvoiceToAddBudget = new Map<Id,Invoice__c>();
        Map<Id,Invoice__c> avanceInvoiceToAddBudget = new Map<Id,Invoice__c>();
        Map<Id,Invoice__c> invoiceToRemoveEngagedBudget = new Map<Id,Invoice__c>();
        Map<Id,Invoice__c> invoiceBaseContractDecompte = new Map<Id,Invoice__c>();
        Set<Id> invoiceAttachedToAssetCodeToUpdate = new Set<Id>();
        
        for (Invoice__c invoice : newInvoices) {
            Invoice__c oldInvoice = oldMap.get(invoice.Id);
            //Invoice Validated
            if( ObjectUtils.isChanged(invoice, oldInvoice, EM012_Invoice.STATUS_API_NAME ) && invoice.get(EM012_Invoice.STATUS_API_NAME) == EM012_Invoice.STATUS_VALIDEE){
               // debut Laila
                invoiceAttachedToAssetCodeToUpdate.add(invoice.Id);
                // fin               
             
                //Avoir
                if(invoice.recordTypeId == ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.AVOIR_INVOICE_RECORD_TYPE_DEV_NAME ) ){
                    avoirInvoiceToAddBudget.put(invoice.Id, invoice);
                }
                //Avance
                else if(invoice.recordTypeId == ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.AVANCE_INVOICE_RECORD_TYPE_DEV_NAME ) ){
                    avanceInvoiceToAddBudget.put(invoice.Id, invoice);
                }
                //Base Contract
                else if(invoice.recordTypeId == ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.BASE_CONTRACT_INVOICE_RECORD_TYPE_DEV_NAME ) ){
                    if(invoice.TECH_IsBaseDecompteContract__c){
                        invoiceBaseContractDecompte.put(invoice.Id, invoice);
                    }else{
                        invoiceToAddBudget.put(invoice.Id, invoice);
                    }
                }
                //Other
                else{
                    invoiceToAddBudget.put(invoice.Id, invoice);
                }
                                
            }
            //Invoice rejected
            if( ObjectUtils.isChanged(invoice, oldInvoice, EM012_Invoice.STATUS_API_NAME ) && invoice.get(EM012_Invoice.STATUS_API_NAME) == EM012_Invoice.STATUS_REJECTED){
                invoiceToRemoveEngagedBudget.put(invoice.Id, invoice);
            }
        }
        if(invoiceToAddBudget.keySet().size() > 0){
            changeRealCommitedAmountBudget(invoiceToAddBudget, true);
        }
        if(avoirInvoiceToAddBudget.keySet().size() > 0){
            changeRealCommitedAmountBudget(avoirInvoiceToAddBudget, false);
        }
        if(avanceInvoiceToAddBudget.keySet().size() > 0){
            changeRealCommitedAmountBudget(avanceInvoiceToAddBudget, false);
            updateContractWithInvoicedAmountOfAvance(avanceInvoiceToAddBudget);
        }
        if(invoiceToRemoveEngagedBudget.keySet().size() > 0){
            decreaseEngagedBudget(invoiceToRemoveEngagedBudget);
        }
        if(invoiceBaseContractDecompte.keySet().size() > 0){
            changeContractsAmountFields(invoiceBaseContractDecompte);
            changeRealAmountBudgetFromDecompteContract(invoiceBaseContractDecompte);
        }
        if(invoiceAttachedToAssetCodeToUpdate.size() > 0){
            updateAssetCodeInvoicedQuantity(invoiceAttachedToAssetCodeToUpdate);
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'handleAfterUpdate', '');
    }

    public static void updateContractWithInvoicedAmountOfAvance(Map<Id,Invoice__c> mapInvoice){
        PAD.debugLogBegin(CLASS_NAME, 'updateContractWithInvoicedAmountOfAvance', '[mapInvoice] :' + mapInvoice);
        Set<Id> contractIds = new Set<Id>();
        for( Invoice__c invoice : mapInvoice.values() ){
            contractIds.add(invoice.Contract__c);
        }
        Map<Id, Contract__c> mapContracts = new Map<Id, Contract__c>( EM008_Contract.getListByIds(contractIds) );
        
        for( Invoice__c invoice : mapInvoice.values() ){
            if(mapContracts.containsKey(invoice.Contract__c)){
                Contract__c contract = mapContracts.get(invoice.Contract__c); 
                if(contract.AdancedAmountInvoiced__c == null){
                    contract.AdancedAmountInvoiced__c = 0;
                }
                contract.AdancedAmountInvoiced__c += invoice.TotalAmountTTC__c;
            }
        }
        ObjectUtils.updateByPassingValidation(mapContracts.values());
        
        PAD.debugLogEnd(CLASS_NAME, 'updateContractWithInvoicedAmountOfAvance', '');
    }

    /**
     * @Description      :   Increase real commited amount budget for validated invoices.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :  
     * @Param            :   mapInvoice	=> map of validated invoice
     * @Return           :   void
     * @Modification Log :
  
     * -------------------------------------------------------------------------------------
     **/
    public static void changeRealCommitedAmountBudget(Map<Id,Invoice__c> mapInvoice, Boolean isIncrease){
        Map<Id, Decimal> mapBudgetAmount = new Map<Id, Decimal>();
        List<InvoiceLine__c> invoiceLines = EM016_InvoiceLine.getListByInvoiceIds(mapInvoice.keySet());
        
        for(InvoiceLine__c invoiceLine : invoiceLines){
            Decimal ttcAmountConverted = SM020_ManageCurrencies.convertToUserCurrency(invoiceLine.TTCAmount__c, invoiceLine.CurrencyIsoCode);
            if(invoiceLine.Budget__c != null){
                if(mapBudgetAmount.containsKey(invoiceLine.Budget__c)){
                    Decimal amount = mapBudgetAmount.get(invoiceLine.Budget__c) + ttcAmountConverted;
                    mapBudgetAmount.put(invoiceLine.Budget__c, amount);
                }else{
                    mapBudgetAmount.put(invoiceLine.Budget__c, ttcAmountConverted);
                }
            }
        }
        if(mapBudgetAmount.keySet().size() > 0){
            List<Budget__c> listBudgets = EM017_Budget.getListByIds(mapBudgetAmount.keySet());
            for(Budget__c budget : listBudgets){
                if(budget.TECH_RealCommitedAmount__c == null){
                    if(isIncrease){
                        budget.TECH_RealCommitedAmount__c = mapBudgetAmount.get(budget.Id);
                    }
                    else{
                        budget.TECH_RealCommitedAmount__c = 0;
                    }
                }else{
                    if(isIncrease){
                        budget.TECH_RealCommitedAmount__c += mapBudgetAmount.get(budget.Id);
                    }else{
                        budget.TECH_RealCommitedAmount__c -= mapBudgetAmount.get(budget.Id);
                    }
                }
            }
            ObjectUtils.updateByPassingValidation(listBudgets);
        }
    }

    public static void changeRealAmountBudgetFromDecompteContract(Map<Id,Invoice__c> mapInvoice){
        Map<Id, Decimal> mapBudgetAmount = new Map<Id, Decimal>();
        List<InvoiceLine__c> invoiceLines = EM016_InvoiceLine.getListByInvoiceIds(mapInvoice.keySet());
        
        for(InvoiceLine__c invoiceLine : invoiceLines){
            
            Decimal ttcAmountConverted = SM020_ManageCurrencies.convertToUserCurrency(invoiceLine.TTCAmount__c, invoiceLine.CurrencyIsoCode);
            
            if(invoiceLine.Budget__c != null){
                if(mapBudgetAmount.containsKey(invoiceLine.Budget__c)){
                    
                    if(invoiceLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_DECOMPTE){
                        Decimal newAmount = mapBudgetAmount.get(invoiceLine.Budget__c) + ttcAmountConverted;
                        mapBudgetAmount.put(invoiceLine.Budget__c, newAmount);
                    }else if(invoiceLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_AVANCE){
                        Decimal newAmount = mapBudgetAmount.get(invoiceLine.Budget__c) - ttcAmountConverted;
                        mapBudgetAmount.put(invoiceLine.Budget__c, newAmount);
                    }

                }else{
                    
                    if(invoiceLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_DECOMPTE){
                        Decimal newAmount = ttcAmountConverted;
                        mapBudgetAmount.put(invoiceLine.Budget__c, newAmount);
                    }else if(invoiceLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_AVANCE){
                        Decimal newAmount = -1 * ttcAmountConverted;
                        mapBudgetAmount.put(invoiceLine.Budget__c, newAmount);
                    }
                }
            }
        }
        if(mapBudgetAmount.keySet().size() > 0){
            List<Budget__c> listBudgets = EM017_Budget.getListByIds(mapBudgetAmount.keySet());
            for(Budget__c budget : listBudgets){
                if(budget.TECH_RealCommitedAmount__c == null){
                    budget.TECH_RealCommitedAmount__c = mapBudgetAmount.get(budget.Id);
                }else{
                    budget.TECH_RealCommitedAmount__c += mapBudgetAmount.get(budget.Id);
                }
            }
            ObjectUtils.updateByPassingValidation(listBudgets);
        }
    }


    /**
     * @Description      :   Decrease engaged budget for rejected invoices.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   mapRejectedInvoices	=> map of rejected invoices
     * @Return           :   void
     * @Modification Log :
    
     * -------------------------------------------------------------------------------------
     **/
    public static void decreaseEngagedBudget(Map<Id,Invoice__c> mapRejectedInvoices){
        Map<Id, InvoiceLine__c> invoiceLines = new Map<Id, InvoiceLine__c>( EM016_InvoiceLine.getListNoGeneratedLinesWithInvoicesIds(mapRejectedInvoices.keySet()) );
        SM018_ManageBudgets.removeOldEngagedBudgets(invoiceLines);
    }

    public static void changeContractsAmountFields(Map<Id, Invoice__c> mapValidatedInvoices){
        PAD.debugLogBegin(CLASS_NAME, 'changeRealRGAmount', '[mapValidatedInvoices] :' + mapValidatedInvoices);
        Set<Id> contractIds = new Set<Id>();
        for( Invoice__c invoice : mapValidatedInvoices.values() ){
            contractIds.add(invoice.Contract__c);
        }
        Map<Id, Contract__c> mapContracts = new Map<Id, Contract__c>( EM008_Contract.getListByIds(contractIds) );
        
        for( Invoice__c invoice : mapValidatedInvoices.values() ){
            if(mapContracts.containsKey(invoice.Contract__c)){
                Contract__c contract = mapContracts.get(invoice.Contract__c); 
                if(contract.HoldbackTotalAmountInvoiced__c == null){
                    contract.HoldbackTotalAmountInvoiced__c = 0;
                }
                if(contract.TotalAmountDecompteInvoiced__c == null){
                    contract.TotalAmountDecompteInvoiced__c = 0;
                }
                if(contract.TotalAmountAvanceDeducted__c == null){
                    contract.TotalAmountAvanceDeducted__c = 0;
                }
                contract.HoldbackTotalAmountInvoiced__c += invoice.HoldbackTotalAmount__c;
                contract.TotalAmountDecompteInvoiced__c += invoice.DecompteTotalAmount__c;
                contract.TotalAmountAvanceDeducted__c += invoice.AvanceTotalAmount__c;
            }
        }
        ObjectUtils.updateByPassingValidation(mapContracts.values());
                
        PAD.debugLogEnd(CLASS_NAME, 'changeRealRGAmount', '');
    }

    public static void updateTotalAmountInvoiced(list<Invoice__c> newInvoices, map<Id,Invoice__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'updateTotalAmountInvoiced', '[newInvoices] :' + newInvoices + ' [oldMap] :' + oldMap);
        
        Set<Id> invoiceBCIds = new Set<Id>();
        Set<Id> invoiceContractIds = new Set<Id>();
        
        Map<Id,Decimal> mapLineAmountInvoiced = new Map<Id,Decimal>();
        Map<Id, Decimal> mapOrderFormAmountInvoiced = new Map<Id, Decimal>();
        
        for (Invoice__c invoice : newInvoices) {
            Invoice__c oldInvoice = oldMap.get(invoice.Id);
            if( ObjectUtils.isChanged(invoice, oldInvoice, EM012_Invoice.STATUS_API_NAME )
                && invoice.get(EM012_Invoice.STATUS_API_NAME) == EM012_Invoice.STATUS_VALIDEE ){
                    
                    if( !ObjectUtils.IsEmpty( (String)invoice.get(EM005_OrderForm.SOBJECT_API_NAME) ) ){
                        invoiceBCIds.add(invoice.Id);
                    }else if( !ObjectUtils.IsEmpty( (String)invoice.get(EM008_Contract.SOBJECT_API_NAME) ) ){
                        invoiceContractIds.add(invoice.Id);
                    }
                }
        }
        
        System.debug('MAP -----------------------------');
        System.debug(invoiceBCIds);
        
        if( !invoiceBCIds.isEmpty() ){
            System.debug('Invoice linked to Order form');
            List<InvoiceLine__c> invoiceLines = EM016_InvoiceLine.getListByInvoiceIds(invoiceBCIds);
            for(InvoiceLine__c invoiceLine : invoiceLines){
                if(String.isNotBlank(invoiceLine.PurchasingLine__c)){
                    //map purchaseingLine
                    if(mapLineAmountInvoiced.containsKey(invoiceLine.PurchasingLine__c)){
                        mapLineAmountInvoiced.put(invoiceLine.PurchasingLine__c, mapLineAmountInvoiced.get(invoiceLine.PurchasingLine__c) + invoiceLine.TTCAmount__c);
                    }else{
                        mapLineAmountInvoiced.put(invoiceLine.PurchasingLine__c, invoiceLine.TTCAmount__c);
                    }
                    
                    //map Order Form
                    if(String.isNotBlank(invoiceLine.PurchasingLine__r.OrderForm__c)){
                       if(mapOrderFormAmountInvoiced.containsKey(invoiceLine.PurchasingLine__r.OrderForm__c)){
                            mapOrderFormAmountInvoiced.put(invoiceLine.PurchasingLine__r.OrderForm__c, mapOrderFormAmountInvoiced.get(invoiceLine.PurchasingLine__r.OrderForm__c) + invoiceLine.TTCAmount__c);
                       }else{
                           mapOrderFormAmountInvoiced.put(invoiceLine.PurchasingLine__r.OrderForm__c, invoiceLine.TTCAmount__c);
                       } 
                    }
                }
            }
            System.debug(mapLineAmountInvoiced);
            if(!mapLineAmountInvoiced.isEmpty()){
                updatePurchasingLineWithAmountInvoiced(mapLineAmountInvoiced);
                updateOrderFormTotalAmountInvoiced(mapOrderFormAmountInvoiced);
            }
        }
        if( !invoiceContractIds.isEmpty() ){
            System.debug('Invoice linked to contract');
            List<InvoiceLine__c> invoiceLines = EM016_InvoiceLine.getListByInvoiceIds(invoiceContractIds);
            for(InvoiceLine__c invoiceLine : invoiceLines){
                if(String.isNotBlank(invoiceLine.ContractLine__c)){
                    //map purchaseingLine
                    if(mapLineAmountInvoiced.containsKey(invoiceLine.ContractLine__c)){
                        mapLineAmountInvoiced.put(invoiceLine.ContractLine__c, mapLineAmountInvoiced.get(invoiceLine.ContractLine__c) + invoiceLine.TTCAmount__c);
                    }else{
                        mapLineAmountInvoiced.put(invoiceLine.ContractLine__c, invoiceLine.TTCAmount__c);
                    }
                }
            }
            System.debug(mapLineAmountInvoiced);
            if(!mapLineAmountInvoiced.isEmpty()){
                updateContractLineWithAmountInvoiced(mapLineAmountInvoiced);
            }
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'updateTotalAmountInvoiced', '');
    }

    @future
    public static void updateOrderFormTotalAmountInvoiced(Map<Id, Decimal> mapOrderFormAmountInvoiced){

        List<OrderForm__c> orderFormList = EM005_OrderForm.getListByIds(mapOrderFormAmountInvoiced.keySet());
        for (OrderForm__c orderForm : orderFormList) {
            if(orderForm.TotalTTCAmountInvoiced__c == null){
               orderForm.TotalTTCAmountInvoiced__c = mapOrderFormAmountInvoiced.get(orderForm.Id);
            }else{
                orderForm.TotalTTCAmountInvoiced__c = orderForm.TotalTTCAmountInvoiced__c + mapOrderFormAmountInvoiced.get(orderForm.Id);
            }
            PAD.debugLogInfo('SM005', 'updateOrderFormTotalAmountInvoiced',
                                'Set total ammount of ' + orderForm.Id + ' to ' + mapOrderFormAmountInvoiced.get(orderForm.Id) );
        }
        if( orderFormList.size() > 0 ){
            ObjectUtils.updateByPassingValidation(orderFormList);
        }
    }

    @future
    public static void updatePurchasingLineWithAmountInvoiced(Map<Id,Decimal> mapPlAmmount){
        
        List<PurchasingLine__c> listPurchasingLine = EM004_PurchasingLine.getListByIds(mapPlAmmount.keySet());
        
        for (PurchasingLine__c line : listPurchasingLine) {
            line.TTCAmountInvoiced__c = mapPlAmmount.get(line.Id);
            PAD.debugLogInfo('SM005', 'updatePurchasingLineWithAmountInvoiced',
                                'Set total ammount of ' + line.Id + ' to ' + mapPlAmmount.get(line.Id) );
        }
        if( listPurchasingLine.size() > 0 ){
            ObjectUtils.updateByPassingValidation(listPurchasingLine);
        }
        
    }

    
    public static void updateContractLineWithAmountInvoiced(Map<Id,Decimal> mapContractAmmount){
        
        List<ContractLine__c> listContractLine = EM009_ContractLine.getListByIds(mapContractAmmount.keySet());
        
        for (ContractLine__c line : listContractLine) {
            line.TTCAmountInvoiced__c = mapContractAmmount.get(line.Id);
            PAD.debugLogInfo('SM005', 'updatePurchasingLineWithAmountInvoiced',
                                'Set total ammount of ' + line.Id + ' to ' + mapContractAmmount.get(line.Id) );
        }
        if( listContractLine.size() > 0 ){
            ObjectUtils.updateByPassingValidation(listContractLine);
        }
        
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création
     * @date Modification 
     * @description : modifier la quantité facturé du code Immo par la quantité  de la ligne de facture attaché
     */
    public static void updateAssetCodeInvoicedQuantity(Set<Id> invIds ){

        Map<Id , Integer > assetCodeInvoicedQuantityMapByInvoiceIds = EM012_Invoice.getAssetCodeInvoicedQuantityMapByInvoiceIds(invIds);
        System.debug('assetCodeInvoicedQuantityMapByInvoiceIds '+assetCodeInvoicedQuantityMapByInvoiceIds);
        List<AssetCode__c> assetCodeList = EM030_AssetCode.getListByIds(assetCodeInvoicedQuantityMapByInvoiceIds.keySet());
        System.debug('assetCodeList '+assetCodeList);
        for(AssetCode__c assetCode : assetCodeList){
            assetCode.InvoicedQuantity__c += assetCodeInvoicedQuantityMapByInvoiceIds.get(assetCode.Id);
        }
        System.debug(' after assetCodeList '+assetCodeList);

        ObjectUtils.updateByPassingValidation(assetCodeList);
    }


    /**
     * @Description      :   global function for before update trigger of Invoice.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   newInvoices	=> new invoices
     * 					:   oldMap	=> old invoices
     * @Return           :   void
     * -------------------------------------------------------------------------------------
     **/
    public static void handleBeforUpdate(list<Invoice__c> newInvoices, map<Id,Invoice__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforUpdate', '[newInvoices] :' + newInvoices + ' [oldMap] :' + oldMap);
        List<Invoice__c> invoiceBaseBonCommande = new List<Invoice__c>();
        Set<Id> BcIds = new Set<Id>();
        
        for (Invoice__c invoice : newInvoices) {
            Invoice__c oldInvoice = oldMap.get(invoice.Id);
            
            //si on change le recordtype de cette facture vers "base bon de commande" il faut qu'on change aussi le status de sap to "EN attente de reception"
            //exp : facture scanne to facture base BC
            if(invoice.Status__c == EM012_Invoice.STATUS_EN_COURS_CREATION && oldInvoice.RecordTypeId != invoice.RecordTypeId && invoice.RecordTypeId == EM012_Invoice.RT_BasicInvoiceOrderForm ){
                invoice.TECH_StatusSentToSAP__c = EM012_Invoice.STATUS_SAP_WAIT_RECEPTION;
            }

            if( ObjectUtils.isChanged(invoice, oldInvoice, EM012_Invoice.STATUS_API_NAME ) && invoice.get(EM012_Invoice.STATUS_API_NAME) == EM012_Invoice.STATUS_VALIDEE){
                //base bon de commande avec satut d'envoie vers sap ='En attente de reception'
                if(invoice.recordTypeId == EM012_Invoice.RT_BasicInvoiceOrderForm && invoice.TECH_StatusSentToSAP__c == EM012_Invoice.STATUS_SAP_WAIT_RECEPTION ){
                    invoiceBaseBonCommande.add(invoice);
                    BcIds.add(invoice.OrderForm__c);
                }
            }    
        }

        if(invoiceBaseBonCommande.size() > 0 && BcIds.size() > 0){
            updateStatusSapAndRelatedBC(invoiceBaseBonCommande,BcIds);
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'handleBeforUpdate', '');
    }
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description fct utilisée dans le after Update d'une facture 
     *              Si facture == ("BaseBonCommande" , "Validé" et "En attente de reception") , 
     *              on regarde si le montant ttc de cette facture  est 'inferieur ou egale' au montant "TECH_AmountToBePaid__c" de BC lié a cette facture
     *                  ==> Si Oui , on réduit le montant "TECH_AmountToBePaid__c" et on change le statut SAP vers "À envoyer à SAP"
     */
    public static void updateStatusSapAndRelatedBC(List<Invoice__c> invoiceBaseBonCommande ,Set<Id> BcIds ){
        Map<Id,OrderForm__c> mapOfByOfId = new Map<Id,OrderForm__c>(EM005_OrderForm.getListByIds(BcIds));
        Map<Id,OrderForm__c> mapOF = new Map<Id,OrderForm__c>(); 

        for(Invoice__c inv : invoiceBaseBonCommande){
            OrderForm__c relatedOF = mapOfByOfId.get(inv.OrderForm__c);
            if(relatedOF != null && relatedOF.TECH_AmountToBePaid__c != null && inv.TotalAmountTTC__c <= relatedOF.TECH_AmountToBePaid__c ){
                mapOfByOfId.get(inv.OrderForm__c).TECH_AmountToBePaid__c -= inv.TotalAmountTTC__c;
                inv.TECH_StatusSentToSAP__c = EM012_Invoice.STATUS_SAP_TO_SEND ;
                mapOF.put(inv.OrderForm__c,mapOfByOfId.get(inv.OrderForm__c));
            }
        }
        if(mapOF.size() > 0){
            ObjectUtils.updateByPassingValidation(mapOF.values());
        }
    }
}