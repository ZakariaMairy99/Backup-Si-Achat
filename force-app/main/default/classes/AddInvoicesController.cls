/**
* @File Name        :  AddInvoicesController
* @Description      :  Apex controller for lightning component LTNG00_AddInvoices && LTNG00_IndexInvoices && LTNG012_InvoiceTile.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public with sharing class AddInvoicesController {
    
    private static String CLASS_NAME = 'AddInvoicesController';
    
    public static String SCAN_INVOICE_RECORD_TYPE_ID = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.SCAN_INVOICE_RECORD_TYPE_DEV_NAME);
    
    /**
    * @Description      :   This method returns Logged in user country.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   user country
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static User getLoggedInUser(){
        PAD.debugLogBegin(CLASS_NAME, 'getLoggedInUsersCountry', '');
        
        User loggedInUser;
        try {
            Id loggedInUserId = UserInfo.getUserId();
            List<User> users = EM010_User.getListByIds(new Set<Id> {loggedInUserId});
            if(!users.isEmpty() && users.size() > 0){
                loggedInUser = users[0];
            }
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getLoggedInUsersCountry', '[RESULTS] :' + loggedInUser);
        return loggedInUser;
    }
    
    @AuraEnabled
    public static Entity__c getFirstEntity() {
        List<Entity__c> entities = [SELECT Id, Name FROM Entity__c LIMIT 1];
        System.debug('entities '+entities);
        return entities.isEmpty() ? null : entities[0];
    }
    
    /**
    * @Description      :   This method returns Invoice with recordType scanné.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   Id of created fake invoice
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static String createFakeInvoice(){
        PAD.debugLogBegin(CLASS_NAME, 'createFakeInvoice', '');
        
        String id = '';
        try {
            Invoice__c invoice = new Invoice__c();
            invoice.InvoiceScanDate__c = Date.today();
            invoice.RecordTypeId = SCAN_INVOICE_RECORD_TYPE_ID;
            //ADD invoice.isFake = true;
            insert invoice;
            id = invoice.Id;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'createFakeInvoice', '[RESULTS] :' + id);
        return id;
    }
    
    /**
    * @Description      :   create invoices based on uploaded files in fake invoice record.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   fakeRecordId => fake invoice Id
    *                       lotName      => Id du lot entered by user
    *                       isCaisseInvoice     => facture de type caisse ou non
    * @Return           :   List of created invoices
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static List<Invoice__c> createInvoices(String fakeRecordId, String lotName, Boolean isCaisseInvoice){
        PAD.debugLogBegin(CLASS_NAME, 'saveFactures', '[fakeRecordId] :' + fakeRecordId + ' [lotName] :' + lotName + '[isCaisseInvoice] :' + isCaisseInvoice);
        try{
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            List<Invoice__c> fakes = EM012_Invoice.getListByIds(new Set<Id>{fakeRecordId});
            
            List<ContentDocumentLink> newFilesLinks = new List<ContentDocumentLink>();
            List<ContentDocumentLink> filesLinks = EM022_ContentDocument.getListContenDocumentLinkByLinkedEntityIds(new Set<Id>{fakeRecordId});
            
            //Update fake invoice as a normale one
            if(fakes.size() > 0){
                Invoice__c inv  = fakes[0];
                inv.LotId__c = lotName;
                inv.InvoiceScanDate__c = Date.today();
                inv.TECH_FactureCaisse__c = isCaisseInvoice;
                //Add inv.isFake = false;
                invoiceList.add(inv);
            }
            
            //Loop on documents links except fisrst one (Leave first one for the fake invoice)
            for( Integer i = 1 ; i < filesLinks.size() ; i++ ){
                Invoice__c inv = new Invoice__c();
                inv.LotId__c = lotName;
                inv.InvoiceScanDate__c = Date.today();
                inv.RecordTypeId = SCAN_INVOICE_RECORD_TYPE_ID;
                inv.TECH_FactureCaisse__c = isCaisseInvoice;
                invoiceList.add(inv);
            }
            //upsert invoiceList;
            ObjectUtils.upsertByPassingValidation(invoiceList);
            
            Integer count = 0;
            // Create new linkes with new invoices
            for ( ContentDocumentLink file : filesLinks ) {
                
                ContentDocumentLink newFileLink = new ContentDocumentLink(
                    LinkedEntityId = invoiceList[count++].Id,
                    ContentDocumentId = file.ContentDocumentId,
                    ShareType = 'I'
                );
                newFilesLinks.add(newFileLink);
            }
            
            //Delete old links cause we can't update them
            delete filesLinks;
            insert newFilesLinks;
            
            PAD.debugLogEnd(CLASS_NAME, 'saveFactures', '[RESULTS] :' + invoiceList);
            return invoiceList;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }
    
    /**
    * @Description      :   delete fake invoice if user stops uploading process.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   Boolean true if delete success
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static Boolean deleteInvoice(String fakeInvoiceId){
        PAD.debugLogBegin(CLASS_NAME, 'deleteInvoice', '[fakeInvoiceId] :' + fakeInvoiceId);
        
        Boolean flag = false;
        try {
            List<Invoice__c> fakes = EM012_Invoice.getListByIds(new Set<Id>{fakeInvoiceId});
            if(fakes.size() > 0){
                delete fakes;
            }
            flag = true;
        } catch (Exception ex) {
            //TODO
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'deleteInvoice', '[RESULTS] :' + flag);
        return flag;
    }
    
    /**
    * @Description      :   get all invoices that needs to be indexed ( Scanned invoices ).
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Return           :   List<ContentDocumentLink> : list of content documents links of all scanned invoices
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static Map<Id, Invoice__c> getScannedInvoicesWithFileId(){
        PAD.debugLogBegin(CLASS_NAME, 'getScannedInvoicesWithFileId', '');
        User currentUser;
        Set<Id> invoiceIds = new Set<Id>();
        Map<Id, Invoice__c> mapContentDocIdInvoice = new Map<Id, Invoice__c>();
        List<ContentDocumentLink> listContentDocLink = new List<ContentDocumentLink>();
        
        List<User> users = EM010_User.getListByIds(new Set<Id> {UserInfo.getUserId()});
        if(!users.isEmpty() && users.size() > 0){
            currentUser = users[0];
        }
        if(currentUser != null){
            if(currentUser.Country__c == EM010_User.PAYS_MAROC){
                if( currentUser.Profile.Name == EM028_Profile.SI_ACHAT_BUREAU_ORDRE_PROFILE_NAME){
                    //false means return only supplier invoice (dont include caisse invoices)
                    listContentDocLink = EM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices(false);
                }else if( currentUser.Profile.Name == EM028_Profile.SI_ACHAT_TRESORIER_PROFILE_NAME ){
                    //true means return only caisse invoices
                    listContentDocLink = EM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices(true);
                }else if( currentUser.Profile.Name.containsIgnoreCase('admin') ){
                	listContentDocLink = EM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices();
            	}
            }else{//CIMA
                listContentDocLink = EM022_ContentDocument.getListContenDocumentLinkOfScannedInvoices();
            }

            for(ContentDocumentLink link : listContentDocLink){
                invoiceIds.add(link.LinkedEntityId);
            }
        }
        
        Map<Id, Invoice__c> mapInvoices = new Map<Id, Invoice__c>(EM012_Invoice.getListByIds(invoiceIds));
        
        for(ContentDocumentLink link : listContentDocLink){
            mapContentDocIdInvoice.put(link.ContentDocumentId, mapInvoices.get(link.LinkedEntityId));
        }
        PAD.debugLogEnd(CLASS_NAME, 'getScannedInvoicesWithFileId', '[RESULTS] :' + mapContentDocIdInvoice);
        return mapContentDocIdInvoice;
    }

    /**
    * @Description      :   get all invoices that needs to be assigned
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   List<ContentDocumentLink> : list of content documents links of all invoiced that need to be assigned
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static Map<Id, Invoice__c>  getToBeAssignedInvoicesWithFileId(){
        PAD.debugLogBegin(CLASS_NAME, 'getToBeAssignedInvoicesWithFileId', '');
        String userCountry;
        Set<Id> invoiceIds = new Set<Id>();
        Map<Id, Invoice__c> mapContentDocIdInvoice = new Map<Id, Invoice__c>();
        List<ContentDocumentLink> listContentDocLink = new List<ContentDocumentLink>();
        
        List<User> users = EM010_User.getListByIds(new Set<Id> {UserInfo.getUserId()});
        if(!users.isEmpty() && users.size() > 0){
            userCountry = users[0].Country__c;
        }

        listContentDocLink = EM022_ContentDocument.getListContenDocumentLinkOfInvoicesToBeAssignedByCountries(new Set<String>{userCountry});
        
        for(ContentDocumentLink link : listContentDocLink){
            invoiceIds.add(link.LinkedEntityId);
        }

        Map<Id, Invoice__c> mapInvoices = new Map<Id, Invoice__c>(EM012_Invoice.getListByIds(invoiceIds));
        
        for(ContentDocumentLink link : listContentDocLink){
            mapContentDocIdInvoice.put(link.ContentDocumentId, mapInvoices.get(link.LinkedEntityId));
        }
        PAD.debugLogEnd(CLASS_NAME, 'getToBeAssignedInvoicesWithFileId', '[RESULTS] :' + mapContentDocIdInvoice);
        return mapContentDocIdInvoice;
    }

    @AuraEnabled
    public static Invoice__c updateAssignedToInvoice(String invoiceId, String assignedToId){
        PAD.debugLogBegin(CLASS_NAME, 'updateAssignedToInvoice', '[invoiceId] :' + invoiceId);
        
        Invoice__c invoice = new Invoice__c();
        try{
            List<Invoice__c> invoices = EM012_Invoice.getListByIds(new Set<Id>{invoiceId});
            if(invoices.size() > 0){
                invoice = invoices[0];
                invoice.Comptable__c = assignedToId;
            }
            ObjectUtils.updateByPassingValidation(invoice);
            
        }catch(Exception ex){
            throw new AuraHandledException( ex.getMessage() );
        }

        PAD.debugLogEnd(CLASS_NAME, 'updateAssignedToInvoice', '[RESULTS] :' + invoice);
        return invoice;
    }

    
    /**
    * @Description      :   reject invoice Status__c => rejected
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   Invoice__c : updated invoice
    * @Modification Log :
    * 1.0       			 					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static Invoice__c rejectInvoice(String invoiceId, String comment){
        PAD.debugLogBegin(CLASS_NAME, 'rejectInvoice', '[invoiceId] :' + invoiceId);
        
        Invoice__c invoice = new Invoice__c();
        List<Invoice__c> invoices = EM012_Invoice.getListByIds(new Set<Id>{invoiceId});
        if(invoices.size() > 0){
            invoice = invoices[0];
            invoice.Status__c = EM012_Invoice.STATUS_REJECTED;
            invoice.Comment__c = comment;
        }
        ObjectUtils.updateByPassingValidation(invoice);
        PAD.debugLogEnd(CLASS_NAME, 'rejectInvoice', '[RESULTS] :' + invoice);
        return invoice;
    } 
    
    /**
    * @Description      :   update invoice based on selected infos by user in indexation of the invoice
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Return           :   Invoice__c : updated invoice
    * @Modification Log :
    * 1.0       			  					D&A TECHNOLOGIES
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static Invoice__c updateInvoice(String invoiceId, String entityId, String supplierInvoiceNumber, Date invoiceDate, String supplierId, String relatedToId, String invoiceContactId){
        PAD.debugLogBegin(CLASS_NAME, 'updateInvoice', '[invoiceId] :' + invoiceId + ' [supplierInvoiceNumber] :' + supplierInvoiceNumber + ' [invoiceDate] :' + invoiceDate + ' [supplierId] :' + supplierId + ' [relatedToId] :' + relatedToId );
        
        Invoice__c invoice = new Invoice__c();
        
        try{
            
            List<Invoice__c> invoices = EM012_Invoice.getListByIds(new Set<Id>{invoiceId});
            if(invoices.size() > 0){
                
                invoice = invoices[0];
                if( invoice.RecordTypeId != ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.SCAN_INVOICE_RECORD_TYPE_DEV_NAME) ){
                    return invoice;
                }
                String relatedToObjectApiName = '';
                sObject relatedToSObject = null;
                
                if(relatedToId != ''){
                    relatedToObjectApiName = ObjectUtils.getObjectApiNameById(relatedToId);
                    invoice.put(relatedToObjectApiName, relatedToId);
                    
                    List<SObject> listObj = DM000_sObjectDescriber.getRecordById(relatedToObjectApiName, DM000_sObjectDescriber.constructFieldListForQueryFrom(relatedToObjectApiName) , new Set<Id>{relatedToId});
                    relatedToSObject = (listObj.size() > 0) ? listObj[0] : null;
                    
                    if(relatedToSObject != null){
                        invoice.CurrencyIsoCode = String.valueOf(relatedToSObject.get('CurrencyIsoCode'));
                    }
                    if(relatedToObjectApiName == EM008_Contract.SOBJECT_API_NAME){
                        if(relatedToSObject != null){
                            Date billingDate = Date.valueOf( relatedToSObject.get('BillingDate__c') );
                            if( billingDate > Date.today()){
                                throw new AuraHandledException(String.format(
                                    Label.AddInvoicesController_ContractNotReadyForInvoice,
                                    new List<String>{ObjectUtils.formatDate(billingDate)}
                                ));
                            }
                        }
                    }
                }
                invoice.Entity__c				 = entityId;
                invoice.InvoiceDate__c           = invoiceDate;
                invoice.Supplier__c              = supplierId;
                invoice.SupplierInvoiceNumber__c = supplierInvoiceNumber;
                invoice.Status__c                = EM012_Invoice.STATUS_EN_COURS_CREATION;
                invoice.RecordTypeId             = EM012_Invoice.getRecordTypeIdByInvoiceRelatedToId(relatedToId);
                if(String.isNotBlank(invoiceContactId) && String.isNotEmpty(invoiceContactId)){
                    invoice.ContactInvoice__c = invoiceContactId;
                }
                ObjectUtils.updateByPassingValidation(invoice);
                
                if(relatedToObjectApiName == EM005_OrderForm.SOBJECT_API_NAME){
                    
                    EM012_Invoice.attachLinesFromOrderForm(invoice.Id, relatedToId);
                    
                }else if(relatedToObjectApiName == EM008_Contract.SOBJECT_API_NAME){
                    
                    if(relatedToSObject != null){
                        Contract__c contract = (Contract__c)relatedToSObject;
                        
                        if( contract.RecordTypeId == ObjectUtils.recordTypeIdByDevName(EM008_Contract.SOBJECT_API_NAME, EM008_Contract.PRICINGCONDITIONS_RECORD_TYPE_DEV_NAME) ){
                            EM012_Invoice.attachLinesFromContract(invoice.Id, relatedToId);
                        }else if( contract.RecordTypeId == ObjectUtils.recordTypeIdByDevName(EM008_Contract.SOBJECT_API_NAME, EM008_Contract.DECOMPTE_RECORD_TYPE_DEV_NAME) ){
                            attachLinesFromContractDecompte(invoice.Id, contract);
                        }
                    }                    
                }else if(relatedToObjectApiName == EM012_Invoice.SOBJECT_API_NAME){
                    EM012_Invoice.attachLinesFromInvoice(invoice.Id, relatedToId);
                }
            }
        }catch(AuraHandledException ex){
            throw ex;
        }catch(Exception ex){ 
            throw new AuraHandledException( ex.getMessage() );
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'updateInvoice', '[RESULTS] :' + invoice);
        return invoice;
    }
    
    @AuraEnabled
    public static Invoice__c updateInvoiceCaisse(String invoiceId, String entityId, String supplierInvoiceNumber, Date invoiceDate, Decimal invoiceAmount, String orderformId, String transactionNumber, String comment){
        System.debug('invoice amount : ' + invoiceAmount + ' orderformId : ' + orderformId + ' comment :' + comment);
        Invoice__c invoice = null;
        try{
            
            List<Invoice__c> invoices = EM012_Invoice.getListByIds(new Set<Id>{invoiceId});
            if(invoices != null && invoices.size() > 0){
                invoice = invoices[0];
                if( invoice.RecordTypeId != ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.SCAN_INVOICE_RECORD_TYPE_DEV_NAME) ){
                    return invoice;
                }
            }
            if(invoice != null){
                List<OrderForm__c> orderForms = EM005_OrderForm.getListByIds(new Set<Id>{orderformId});
                if(orderForms != null && orderForms.size() > 0){
                    invoice.OrderForm__c 				= orderForms[0].Id;
                    invoice.Supplier__c 				= orderForms[0].Provider__c;
                    invoice.Entity__c					= entityId;
                    invoice.TransactionNumber__c		= transactionNumber;
                    invoice.InvoiceDate__c           	= invoiceDate;
                    invoice.SupplierInvoiceNumber__c 	= supplierInvoiceNumber;
                    invoice.Status__c                	= EM012_Invoice.STATUS_EN_COURS_CREATION;
                    invoice.RecordTypeId				= ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.CAISSE_INVOICE_RECORD_TYPE_DEV_NAME);
                    invoice.Comment__c					= comment;
                    invoice.CurrencyIsoCode				= orderForms[0].CurrencyIsoCode;
                    invoice.PaymentMethod__c            = EM012_Invoice.CAISSE_PAYMENTMETHOD;
                    invoice.PaymentCondition__c         = EM012_Invoice.IMMEDIAT_PAYMENTCONDITION;
                    invoice.PostingDate__c              = System.today();

                }
                System.debug(' invoice invoice'+invoice);
                String lineRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM016_InvoiceLine.SOBJECT_API_NAME, EM016_InvoiceLine.INVOICE_LINE_CAISSE_TYPE_DEV_NAME);
                System.debug(' invoice lineRecordTypeId'+lineRecordTypeId);

                List<PurchasingLine__c> orderFormLines = EM004_PurchasingLine.getListByBCIds(new Set<Id>{orderformId});
                System.debug(' invoice orderFormLines'+orderFormLines);

                List<InvoiceLine__c> linesToAdd = new List<InvoiceLine__c>();
                for (PurchasingLine__c purshasingLine : orderFormLines) {
                    InvoiceLine__c invoiceLine = new InvoiceLine__c(
                        RecordTypeId				= lineRecordTypeId,
                        Invoice__c 					= invoice.Id,
                        CurrencyIsoCode				= invoice.CurrencyIsoCode,
                        Entity__c					= entityId,
                        CostCenter__c 				= purshasingLine.CostCenter__c,
                        PurchaseFamilyCode__c  		= purshasingLine.PurchaseFamilyCode__c,
                        Budget__c					= purshasingLine.Budget__c,
                        ProductName__c         		= purshasingLine.ProductName__c,
                        FullDescription__c 			= comment,
                        TECH_AutoGeneratedLine__c 	= true,
                        UnitPriceHT__c 				= invoiceAmount,
                        PurchasingLine__c			= purshasingLine.Id,
                        Quantity__c					= 1
                    );
                    System.debug(' invoice invoiceLine'+invoiceLine);

                    linesToAdd.add(invoiceLine);
                }
                List<SObject> listSobj = new List<SObject>();
                listSobj.add(invoice);
                listSobj.addAll(linesToAdd);
                ObjectUtils.upsertByPassingValidation(listSobj);
               // ApprovalProcessActionsController.submitProcessAction(invoice.Id, comment);
            }
        }
        catch(AuraHandledException ex){
            System.debug(' updateInvoiceCaisse AuraHandledException : '+ex.getLineNumber()+' msg:'+ex.getMessage());
            throw ex;
                    
        }catch(Exception ex){
            System.debug(' updateInvoiceCaisse Exception line : '+ex.getLineNumber()+' msg:'+ex.getMessage());
            throw new AuraHandledException(ex.getMessage());
            
        }
        return invoice;
    }
    
    @AuraEnabled
    public static Invoice__c switchInvoiceToAvance(String invoiceId){
        Invoice__c currentInvoice = new Invoice__c();
        try{
            List<InvoiceLine__c> listInvoiceLines = new List<InvoiceLine__c>();
            List<Invoice__c> invoiceList = EM012_Invoice.getListByIds(new Set<Id>{invoiceId});
            if(invoiceList != null && invoiceList.size() > 0){
                currentInvoice =  invoiceList[0];
                currentInvoice.RecordTypeId = ObjectUtils.recordTypeIdByDevName(EM012_Invoice.SOBJECT_API_NAME, EM012_Invoice.AVANCE_INVOICE_RECORD_TYPE_DEV_NAME);
                ObjectUtils.updateByPassingValidation(currentInvoice);
                
                List<InvoiceLine__c> invoiceLines = EM016_InvoiceLine.getListByInvoiceIds(new Set<Id>{invoiceId});
                if(invoiceLines != null && invoiceLines.size() > 0){
                    delete invoiceLines;
                }
                
                List<ContractLine__c> contractAvanceLines = EM009_ContractLine.getListAvanceLinesByContractIds(new Set<Id>{currentInvoice.Contract__c});
                if(contractAvanceLines != null){
                    String lineRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM016_InvoiceLine.SOBJECT_API_NAME, EM016_InvoiceLine.INVOICE_LINE_AVANCE_RECORD_TYPE_DEV_NAME);
                    for (ContractLine__c contractLine : contractAvanceLines) {
                        InvoiceLine__c invoiceLine 	= new InvoiceLine__c(
                            RecordTypeId				= lineRecordTypeId,
                            ContractLine__c        		= contractLine.Id,
                            PurchaseFamilyCode__c  		= contractLine.PurchaseFamilyCode__c,
                            TVACode__c             		= contractLine.TVACode__c,
                            FullDescription__c     		= contractLine.CompleteDescription__c,
                            ProductName__c         		= contractLine.CompleteDescription__c,
                            CurrencyIsoCode        		= contractLine.CurrencyIsoCode,
                            Invoice__c             		= invoiceId,
                            UnitPriceHT__c         		= 0,
                            Quantity__c            		= 1,
                            VATAmount__c				= 0,
                            CostCenter__c          		= contractLine.CostCenter__c,
                            Entity__c					= contractLine.Entity__c,
                            Budget__c					= contractLine.Budget__c,
                            TTCAmountInvoiced__c    	= contractLine.TTCAmountInvoiced__c,
                            TTCAmountNotInvoiced__c		= contractLine.TTCAmountNotInvoiced__c,
                            TECH_AutoGeneratedLine__c 	= true
                        );
                        listInvoiceLines.add(invoiceLine);
                    }
                    if(listInvoiceLines.size() > 0){
                        ObjectUtils.insertRecord(listInvoiceLines);
                    }
                }
            }
        }catch(Exception ex){
            throw new AuraHandledException( ex.getMessage() );
        }
        return currentInvoice;
    } 
    
    public static void attachLinesFromContractDecompte(Id invoiceId, Contract__c contract){
        System.debug('attachLinesFromContractDecompte');
        List<ContractLine__c> contractLines = EM009_ContractLine.getListByContractIds(new Set<Id>{contract.Id});
        List<ContractLine__c> contractAvanceLines = new List<ContractLine__c>();
        List<ContractLine__c> decompteLines = new List<ContractLine__c>();
        List<InvoiceLine__c> linesToAdd = new List<InvoiceLine__c>();
        
        for( ContractLine__c contractLine : contractLines ){
            if(contractLine.isAvance__c){
                contractAvanceLines.add(contractLine);
            }else{
                decompteLines.add(contractLine);
            }
        }
        System.debug(' contractAvanceLines '+contractAvanceLines);
        System.debug(' decompteLines '+decompteLines);

        String lineRecordTypeId = ObjectUtils.recordTypeIdByDevName(EM016_InvoiceLine.SOBJECT_API_NAME, EM016_InvoiceLine.INVOICE_LINE_BASE_CONTRACT_DECOMPTE_TYPE_DEV_NAME);
        
        //Add avance lines
        for( ContractLine__c contractLine : contractAvanceLines ){
            InvoiceLine__c invoiceLine 	= new InvoiceLine__c(
                RecordTypeId				= lineRecordTypeId,
                Type__c						= EM016_InvoiceLine.INVOICE_LINE_TYPE_AVANCE,
                ContractLine__c        		= contractLine.Id,
                PurchaseFamilyCode__c  		= contractLine.PurchaseFamilyCode__c,
                TVACode__c             		= contractLine.TVACode__c,
                FullDescription__c     		= contractLine.CompleteDescription__c,
                ProductName__c         		= Label.DeductedAdvance,
                CurrencyIsoCode        		= contractLine.CurrencyIsoCode,
                Invoice__c             		= invoiceId,
                UnitPriceHT__c         		= 0,
                Quantity__c            		= 1,
                VATAmount__c				= 0,
                CostCenter__c          		= contractLine.CostCenter__c,
                Entity__c					= contractLine.Entity__c,
                Budget__c					= contractLine.Budget__c,
                TTCAmountInvoiced__c    	= contractLine.TTCAmountInvoiced__c,
                TTCAmountNotInvoiced__c		= contractLine.TTCAmountNotInvoiced__c,
                AssetCode__c                = contractLine.AssetNumber__c,
                TECH_AutoGeneratedLine__c 	= true
            );
            linesToAdd.add(invoiceLine);
        }
        
        //Add RG Line
        for( ContractLine__c contractLine : decompteLines ){
            linesToAdd.add(new InvoiceLine__c(
                RecordTypeId				= lineRecordTypeId,
                Type__c						= EM016_InvoiceLine.INVOICE_LINE_TYPE_RG,
                ContractLine__c        		= contractLine.Id,
                PurchaseFamilyCode__c  		= contractLine.PurchaseFamilyCode__c,
                TVACode__c             		= contractLine.TVACode__c,
                //FullDescription__c     		= contractLine.CompleteDescription__c,
                ProductName__c         		= Label.RGAmount,
                CurrencyIsoCode        		= contract.CurrencyIsoCode,
                Invoice__c             		= invoiceId,
                UnitPriceHT__c         		= 0,
                Quantity__c            		= 1,
                VATAmount__c				= 0,
                CostCenter__c          		= contractLine.CostCenter__c,
                Entity__c					= contract.Entity__c,
                Budget__c					= contractLine.Budget__c,
                AssetCode__c                = contractLine.AssetNumber__c,
                //TTCAmountInvoiced__c    	= contractLine.TTCAmountInvoiced__c,
                //TTCAmountNotInvoiced__c		= contractLine.TTCAmountNotInvoiced__c,
                TECH_AutoGeneratedLine__c 	= true
            ));
        }
        
        
        //Add Decompte lines
        System.debug('Add Decompte lines '+contractAvanceLines.size());
        for( ContractLine__c contractLine : decompteLines ){
            System.debug('///'+contractLine.TVACode__c);
            InvoiceLine__c invoiceLine 	= new InvoiceLine__c(
                RecordTypeId				= lineRecordTypeId,
                Type__c						= EM016_InvoiceLine.INVOICE_LINE_TYPE_DECOMPTE,
                ContractLine__c        		= contractLine.Id,
                PurchaseFamilyCode__c  		= contractLine.PurchaseFamilyCode__c,
                TVACode__c             		= contractLine.TVACode__c,
                FullDescription__c     		= contractLine.CompleteDescription__c,
                ProductName__c         		= Label.Decompte,
                CurrencyIsoCode        		= contractLine.CurrencyIsoCode,
                Invoice__c             		= invoiceId,
                UnitPriceHT__c         		= 0,
                Quantity__c            		= 1,
                VATAmount__c				= 0,
                CostCenter__c          		= contractLine.CostCenter__c,
                Entity__c					= contractLine.Entity__c,
                Budget__c					= contractLine.Budget__c,
                TTCAmountInvoiced__c    	= contractLine.TTCAmountInvoiced__c,
                TTCAmountNotInvoiced__c		= contractLine.TTCAmountNotInvoiced__c,
                AssetCode__c                = contractLine.AssetNumber__c,
                TECH_AutoGeneratedLine__c 	= true
            );
            linesToAdd.add(invoiceLine);
        }
        if(linesToAdd != null && linesToAdd.size() > 0){
            ObjectUtils.insertRecord(linesToAdd);
        }
    }
      /**
    * @Description      :   delete file 
    * @Author           :   JASSOUR Fatima Ezzahra
    * @date             :   26/09/2024
    * @Return           :   
    * @Modification Log :
    * 1.0       			 					JASSOUR Fatima Ezzahra
    * -------------------------------------------------------------------------------------
    **/
    @AuraEnabled
    public static void deleteFile(String documentId) {
        try {
            // Get the ContentDocumentLink that refers to the file
            List<ContentDocumentLink> links = [
                SELECT ContentDocumentId 
                FROM ContentDocumentLink 
                WHERE ContentDocumentId = :documentId
            ];
            
            // Delete the ContentDocument (file)
            if (!links.isEmpty()) {
                ContentDocument document = [
                    SELECT Id FROM ContentDocument WHERE Id = :documentId LIMIT 1
                ];
                delete document;
            }
        } catch (Exception ex) {
            throw new AuraHandledException('Error deleting file: ' + ex.getMessage());
        }
    }
}