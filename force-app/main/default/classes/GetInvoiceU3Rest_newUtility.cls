/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 10-15-2024
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/

/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 10-15-2024
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class GetInvoiceU3Rest_newUtility {
    public final static Integer DEFAULT_DECIMAL_PLACES = 2;
    public final static String RT_PassengerSupplier = EM001_Account.RT_PassengerSupplier;
    public final static String RT_AvoirInvoice = EM012_Invoice.RT_Avoir;
    public final static String RT_Avance = EM012_Invoice.RT_Avance;
    public final static String RT_ContractBaseInvoice = EM012_Invoice.RT_ContractBaseInvoice;
    public final static String RT_BasicInvoiceOrderForm = EM012_Invoice.RT_BasicInvoiceOrderForm;
    public final static Map<String,String> mapFixedValues = EM040_InterfaceParameterMdt.getMapByInterfaceName(new Set<String>{'U3'});
    //#CH03: Start
    public final static Map<String,Interface_U3_RAS__mdt> mapRASFixedValues = EM044_InterfaceU3RASmdt.getMapByInterfaceName(new Set<String>{'U3'});
    public final static List<String> PAYS_CIMA = new List<String>{'CI', 'CM', 'GA','SN'};
    //#CH03: End

    //#CH01 : Start
    public final static Decimal AUTO_ENTREPRENEUR_MONTANT_CA = Decimal.valueOf(System.Label.AutoEntrepreneurMontantCA);
    //#CH01 : End

    //update les factures et paiementTechs  (le field TECH_TaggedRecordToSend__c='true')
    @TestVisible
    public static void updateTaggedElementsToSend(List<SObject> recordsToUpdate) {
        if(recordsToUpdate != null && recordsToUpdate.size() > 0 ){
            for(SObject obj : recordsToUpdate){
                obj.put('TECH_TaggedRecordToSend__c',true);
            }
            ObjectUtils.updateByPassingValidation(recordsToUpdate);
        }
    }

    //update les factures et paiementTechs envoyer a SAP (le field TECH_StatusSentToSAP__c='Envoyer à SAP')
    @TestVisible
    public static void updateElementsSendedToSAP(List<SObject> recordsToUpdate) {
        if(recordsToUpdate != null && recordsToUpdate.size() > 0 ){
            for(SObject obj : recordsToUpdate){
                String namePost = (String)obj.get('Name');
                if( obj.get('TECH_RefKeySap__c') != null ){
                    String oldRefKey = (String)obj.get('TECH_RefKeySap__c');
                    String subsNumber = oldRefKey.remove(namePost);
                    if(subsNumber == ''){
                        namePost += '-1';
                    }else{
                        Integer index = Integer.valueof(subsNumber.remove('-'));
                        index++;
                        namePost += '-'+ index;
                    }
                }

                obj.put('TECH_RefKeySap__c',namePost);
                obj.put('TECH_StatusSentToSAP__c',EM012_Invoice.STATUS_SAP_SENDED);
                obj.put('TECH_SapSentDate__c',System.today());
                obj.put('TECH_TaggedRecordToSend__c',false);
            }
    
            ObjectUtils.updateByPassingValidation(recordsToUpdate);
        }
    }


    @TestVisible
    public static Decimal setFloorScale(Decimal toround){
        if(toround != null){
            return toround.setScale(DEFAULT_DECIMAL_PLACES,System.RoundingMode.FLOOR);
        }else{
            return null;
        }
    }

    @TestVisible
    public static List<WR005_ResponseU3Wrapper.DL_Wrapper> cloneDLs(List<WR005_ResponseU3Wrapper.DL_Wrapper> dlsToClone){
        if( dlsToClone != null && dlsToClone.size()>0 ){
            List<WR005_ResponseU3Wrapper.DL_Wrapper> clonedDls = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
            for( WR005_ResponseU3Wrapper.DL_Wrapper dlToClone : dlsToClone ){
                WR005_ResponseU3Wrapper.DL_Wrapper newDl = new WR005_ResponseU3Wrapper.DL_Wrapper(null);
                newDl.recordTypeIndicator = dlToClone.recordTypeIndicator;
                newDl.item = dlToClone.item;
                newDl.dataGroupIndicator = dlToClone.dataGroupIndicator;
                newDl.glAccount = dlToClone.glAccount;
                newDl.itemText = dlToClone.itemText;
                newDl.costCenter = dlToClone.costCenter;
                newDl.internalOrder = dlToClone.internalOrder;
                newDl.businessArea = dlToClone.businessArea;
                newDl.profitCenter = dlToClone.profitCenter;
                newDl.segment = dlToClone.segment;
                newDl.assignment = dlToClone.assignment;
                newDl.vatCode = dlToClone.vatCode;
                newDl.transactionType = dlToClone.transactionType;
                newDl.referenceKey1 = dlToClone.referenceKey1;
                newDl.referenceKey2 = dlToClone.referenceKey2;
                newDl.referenceKey3 = dlToClone.referenceKey3;
                newDl.assetNumber = dlToClone.assetNumber;
                newDl.assetSubnumber = dlToClone.assetSubnumber;
                newDl.vendorNo = dlToClone.vendorNo;
                newDl.baselineDateForDueDateCalculation = dlToClone.baselineDateForDueDateCalculation;
                newDl.termsOfPaymentKey = dlToClone.termsOfPaymentKey;
                newDl.paymentMethod = dlToClone.paymentMethod;
                newDl.paymentBlockKey = dlToClone.paymentBlockKey;
                newDl.bankCreditPartner = dlToClone.bankCreditPartner;
                newDl.partnerBank = dlToClone.partnerBank;
                newDl.vendorTitle = dlToClone.vendorTitle;
                newDl.vendorName1 = dlToClone.vendorName1;
                newDl.vendorName2 = dlToClone.vendorName2;
                newDl.vendorName3 = dlToClone.vendorName3;
                newDl.vendorName4 = dlToClone.vendorName4;
                newDl.vendorStreet = dlToClone.vendorStreet;
                newDl.vendorCity = dlToClone.vendorCity;
                newDl.vendorPoBox = dlToClone.vendorPoBox;
                newDl.vendorPostalCode = dlToClone.vendorPostalCode;
                newDl.vendorCountry = dlToClone.vendorCountry;
                newDl.vendorRegion = dlToClone.vendorRegion;
                newDl.vendorTaxNumber1 = dlToClone.vendorTaxNumber1;
                newDl.vendorTaxNumber2 = dlToClone.vendorTaxNumber2;
                newDl.vendorIban = dlToClone.vendorIban;
                newDl.vendorBankAccount = dlToClone.vendorBankAccount;
                newDl.vendorBankKey = dlToClone.vendorBankKey;
                newDl.vendorBankCountryKey = dlToClone.vendorBankCountryKey;
                newDl.vendorBankControlKey = dlToClone.vendorBankControlKey;
                newDl.vendorVATRegNumber = dlToClone.vendorVATRegNumber;
                newDl.indicatorForWithholdingTaxType = dlToClone.indicatorForWithholdingTaxType;
                newDl.withholdingTaxCode = dlToClone.withholdingTaxCode;
                newDl.withholdingTaxBaseAmount = dlToClone.withholdingTaxBaseAmount;
                newDl.withholdingTaxAmount = dlToClone.withholdingTaxAmount;
                newDl.taxBaseAmountInDocumentCurrency = dlToClone.taxBaseAmountInDocumentCurrency;
                newDl.taxAmountInDocumentCurrency = dlToClone.taxAmountInDocumentCurrency;
                newDl.transactionCurrencyAmount = dlToClone.transactionCurrencyAmount;
                newDl.companyCurrencyAmount = dlToClone.companyCurrencyAmount;
                newDl.dataFlwo = dlToClone.dataFlwo;
                
                clonedDls.add(newDl);
            }
            if(clonedDls.size()>0){
                return clonedDls;
            }
        }
            
        return null;
    }

    public static WR005_ResponseU3Wrapper.DL_Wrapper setNullValueToRestOfDLs (WR005_ResponseU3Wrapper.DL_Wrapper newDL){
        newDL.internalOrder = null;
        newDL.businessArea = null;
        newDL.profitCenter = null;
        newDL.segment = null;
        newDL.assignment = null;
        newDL.referenceKey2 = null;
        newDL.referenceKey3 = null;
        newDL.baselineDateForDueDateCalculation = null;
        newDL.paymentBlockKey = null;
        newDL.bankCreditPartner = null;
        newDL.vendorName3 = null;
        newDL.vendorName4 = null;
        newDL.vendorPoBox = null;
        newDL.companyCurrencyAmount = null;
        return newDL;
    }

    //CH03: Start
    //RAS CIMA
    @TestVisible
    public static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLTypeS_RAS_CIMA(Integer itemNum, Invoice__c inv, Decimal montantRas){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDL.dataGroupIndicator = 'S';
        if( inv.Entity__r.EntityCode__c != null ){
            String entiteCode = inv.Entity__r.EntityCode__c;
            newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode); 
        }
        String Country = inv.Supplier__r.Country__c;
        //Code de la retenue à la source
        String What = inv.Supplier__r.WHTCode__c;
        
        newDL.glAccount = mapRASFixedValues.get(What).code_comptable__c;


        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);

        newDL.vatCode = 'V0';
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-TVA-' +referenceNum; //salesforceInvoice name or id ??
        
        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            newDL.taxBaseAmountInDocumentCurrency = String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantRas) ;//ttc
        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = '-' + String.valueOf(montantRas) ;//ttc
        }

        return setNullValueToRestOfDLs(newDL);        
    }
    //#CH03 : End

    //#CH01 : Start
    @TestVisible
    public static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLTypeS_RAS(Integer itemNum, Invoice__c inv, Decimal montantRas){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDL.dataGroupIndicator = 'S';
        if( inv.Entity__r.EntityCode__c != null ){
            String entiteCode = inv.Entity__r.EntityCode__c;
            newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode); 
        }
        newDL.glAccount = mapFixedValues.get('defaultGlAccountRAS_MA');

        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);

        newDL.vatCode = 'V0';
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-RAS-' +referenceNum; //salesforceInvoice name or id ??
        
        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            newDL.taxBaseAmountInDocumentCurrency = String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantRas) ;//ttc
        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = '-' + String.valueOf(montantRas) ;//ttc
        }
 
        return setNullValueToRestOfDLs(newDL);        
    }
    //#CH01 : End
    
    //#CH02 : Start
    @TestVisible
    public static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLTypeS_RAS_loif(Integer itemNum, Invoice__c inv, Decimal montantRas){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDL.dataGroupIndicator = 'S';
        if( inv.Entity__r.EntityCode__c != null ){
            String entiteCode = inv.Entity__r.EntityCode__c;
            newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode); 
        }
        newDL.glAccount = mapFixedValues.get('defaultGlAccountRAS_MA_Loif');

        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);

        newDL.vatCode = 'V0';
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-TVA-' +referenceNum; //salesforceInvoice name or id ??
        
        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            newDL.taxBaseAmountInDocumentCurrency = String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantRas) ;//ttc
        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = '-' + String.valueOf(montantRas) ;//ttc
        }

        return setNullValueToRestOfDLs(newDL);        
    }
    //#CH02 : End

    @TestVisible
    public static List<WR005_ResponseU3Wrapper.DL_Wrapper> getMappingDLsCaseOfPaiementTech(TechnicalPayment__c techPaimt){
        List<WR005_ResponseU3Wrapper.DL_Wrapper> dlList = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
        //1==> remplir k1/ k2 line 
        dlList.add( getMappingDLHeader(1,techPaimt) );

        //2==> remplir une ligne de type S
        WR005_ResponseU3Wrapper.DL_Wrapper newDLTypeS = new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDLTypeS.dataGroupIndicator = 'S';
        newDLTypeS.costCenter = techPaimt.CostCenter__r.CostCenterCode__c;
        newDLTypeS.glAccount = techPaimt.PurchaseFamilyCode__r.GeneralLedger__c;//Compte comptable dans Code famille achat
        newDLTypeS.transactionType = mapFixedValues.get('transactionType');//Fixed Value : « F15 » for S,K1,K2 and empty for other grps
        newDLTypeS.item = '2';
        newDLTypeS.itemText = techPaimt.Comment__c;
        newDLTypeS.vatCode = techPaimt.TVACode__r.VATCodeNumber__c;//zz
        newDLTypeS.referenceKey1 = techPaimt.Name + '-001'; //salesforceInvoice name or id ??

        Decimal htAmount = setFloorScale(techPaimt.HTAmount__c);
        Decimal tvaAmount = 0 ;
        if( techPaimt.TVACode__c != null ){
            tvaAmount = (htAmount * (Decimal)techPaimt.TVACode__r.VAT__c ) / 100;
            tvaAmount = setFloorScale(tvaAmount);
        } 
        Decimal montantTTC = htAmount + tvaAmount;

        newDLTypeS.taxBaseAmountInDocumentCurrency =String.valueOf(htAmount);//ht
        newDLTypeS.taxAmountInDocumentCurrency = String.valueOf(tvaAmount);//montant tva
        newDLTypeS.transactionCurrencyAmount = String.valueOf(montantTTC) ;//ttc

        //le cas de tva autoliquide
        if(techPaimt.TVACode__r.AutoLiquidation__c == true){
            //mettre le montantHt dans le DLheader(K1OrK2) au lieu de ttc
            dlList.get(0).transactionCurrencyAmount = '-' + String.valueOf(htAmount);
        }
        
        dlList.add(setNullValueToRestOfDLs(newDLTypeS));
        
        return dlList;
    }

    @TestVisible
    public static List<WR005_ResponseU3Wrapper.Error> checkRequest( WR004_RequestU3Wrapper requestRecord ) {
        List<WR005_ResponseU3Wrapper.Error> errors = new List<WR005_ResponseU3Wrapper.Error>();
        if( requestRecord.fromDate == null || requestRecord.fromDate == '' ){
            //Error Code : 0001  
            WR005_ResponseU3Wrapper.Error err = new WR005_ResponseU3Wrapper.Error('0001',String.format(Label.RestEmptyFieldErrorMsg, new List<String>{'fromDate'})); 
            errors.add(err);
        }else{
            try{
                DateTime dt = Datetime.valueOf(requestRecord.fromDate);
            }catch(Exception e){
                //Error Code : 0002
                WR005_ResponseU3Wrapper.Error err = new WR005_ResponseU3Wrapper.Error('0002',String.format(Label.RestInvalidDateErrorMsg, new List<String>{'fromDate'})); 
                errors.add(err);
            }
        }
        return errors;
    }

    public static String getSoqlFilter(WR004_RequestU3Wrapper requestFilter , String objName){
        List<String> filterLst = new List<String>();
        System.debug('FromDate in POST Request ================*******************************************');
        System.debug(requestFilter.fromDate);
        
        DateTime dt = Datetime.valueOf(requestFilter.fromDate);
        
        System.debug('FromDate after changement To GMT ================*******************************************');
        System.debug(dt.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));
          
        if(objName == 'Invoice__c'){
             filterLst.add(
                '(RecordTypeId != \'' + EM012_Invoice.RT_Caisse + '\'' +
                ' OR (RecordTypeId =\'' + EM012_Invoice.RT_Caisse + '\' AND Supplier__r.IsFournisseurCaisse__c = true AND Supplier__r.Country__c IN (\'CM\', \'CI\', \'GA\', \'SN\')))'
            );
            //filterLst.add('RecordTypeId !=\''+EM012_Invoice.RT_Avance+'\'');///different de avance
        }
        filterLst.add('TECH_StatusSentToSAP__c =\''+EM012_Invoice.STATUS_SAP_TO_SEND+'\'');
        filterLst.add('Status__c =\''+EM012_Invoice.STATUS_VALIDEE+'\'');
        String condition1 = String.join(filterLst, ' AND ' );

        List<String> filterLstForSecondCond = new List<String>();
        filterLstForSecondCond.add('LastModifiedDate >= '+dt.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));
        filterLstForSecondCond.add('TECH_TaggedRecordToSend__c = true');
        String condition2 = String.join(filterLstForSecondCond, ' OR ' );
		System.debug('querry condition : '+ condition1 + ' AND (' + condition2 + ')');
        return condition1 + ' AND (' + condition2 + ')';
    }

    @TestVisible
    public static String dateToU3DateFormat(Date input){
        if(input != null){
            Datetime output = input;
            return output.format('yyyyMMdd');
        }else{
            return null;
        }
    }

    @TestVisible
    public static WR005_ResponseU3Wrapper.DH_Wrapper getMappingDH(SObject obj){
        
        WR005_ResponseU3Wrapper.DH_Wrapper newDH =new WR005_ResponseU3Wrapper.DH_Wrapper();
        
        if(obj.getsObjectType() == Invoice__c.sObjectType){
            newDH.headerText = (String)obj.get('SupplierInvoiceNumber__c');//Local Invoice Number In Salesforce??
            newDH.documentDate = dateToU3DateFormat((Date)obj.get('InvoiceDate__c'));

            if( ((String)obj.get('RecordTypeId')) == RT_AvoirInvoice ){
                newDH.documentType = mapFixedValues.get('transactionTypeCreditNote');//KJ
            }else{ 
                newDH.documentType = mapFixedValues.get('transactionTypeInvoice');//KR
            }

        }else{
            newDH.headerText = (String)obj.get('Name');
            newDH.documentDate = dateToU3DateFormat((Date)obj.get('TechnicalPaymentDate__c'));
            newDH.documentType = mapFixedValues.get('transactionTypeInvoice');// « KJ » for Credit Note and « KR » for Invoice and TechnicalPaiement ??
        }

        if(obj.get('TECH_RefKeySap__c') == null){
            newDH.referenceKey = (String)obj.get('Name');//Invoice Number from the supplier??
        }else{
            String oldRefKey = (String)obj.get('TECH_RefKeySap__c');
            String namePost = (String)obj.get('Name');
            String subsNumber = oldRefKey.remove(namePost);
            if(subsNumber == ''){
                namePost += '-1';
            }else{
                Integer index = Integer.valueof(subsNumber.remove('-'));
                index++;
                namePost += '-'+ index;
            }
            newDH.referenceKey = namePost;
        }

        newDH.companyCode = (String)obj.getSObject('Entity__r').get('EntityCode__c');
        newDH.transactionOrDocumentCurrencyCode = (String)obj.get('CurrencyIsoCode');
        newDH.companyCurrencyCode = (String)obj.getSObject('Entity__r').get('CurrencyIsoCode');
        //newDH.postingDate = dateToU3DateFormat((Date)obj.get('PostingDate__c'));
        newDH.postingDate = dateToU3DateFormat(System.today());

        //null values
        newDH.ledgerGroup = null;
        newDH.translationDate = null;

        return newDH;        
    }

    @TestVisible
    public static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLHeader(Integer itemNum, SObject obj){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        if( ((String)obj.getSObject('Supplier__r').get('RecordTypeId')) == RT_PassengerSupplier ){
            
            /************************************************ K2 Case **********************************************/
            newDL.dataGroupIndicator = 'K2';
            newDL.vendorTitle = (String)obj.getSObject('Supplier__r').get('Gender__c');
            newDL.vendorName1 = (String)obj.getSObject('Supplier__r').get('Name');
            newDL.vendorName2 = (String)obj.getSObject('Supplier__r').get('OtherName__c');
            newDL.vendorStreet = (String)obj.getSObject('Supplier__r').get('BillingStreet');
            newDL.vendorCity = (String)obj.getSObject('Supplier__r').get('BillingCity');
            //newDL.vendorPoBox = inv.Supplier__r.;//??
            newDL.vendorPostalCode = (String)obj.getSObject('Supplier__r').get('BillingPostalCode');
            newDL.vendorCountry = (String)obj.getSObject('Supplier__r').get('BillingCountryCode__c');
            newDL.vendorRegion = (String)obj.getSObject('Supplier__r').get('Billingstate');

            newDL.vendorTaxNumber1 = (String)obj.getSObject('Supplier__r').get('FiscalIdentifier__c');//N° Siret??
            if(newDL.vendorCountry == 'MA'){
                newDL.vendorTaxNumber2 = (String)obj.getSObject('Supplier__r').get('PatentNumber__c');//N° Siren??
                newDL.vendorVATRegNumber = (String)obj.getSObject('Supplier__r').get('RC__c');//??
            }

            newDL.vendorIban = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('IBANCode__c'));
            newDL.vendorBankAccount = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('AccountNumber__c'));
            newDL.vendorBankKey = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('BankKey__c'));
            newDL.vendorBankCountryKey = (String)obj.getSObject('Supplier__r').get('BankCountry__c');
            newDL.vendorBankControlKey = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('ControlKey__c'));
            
            //fixed value 
            newDL.vendorNo = mapFixedValues.get('defaultOneTimeVendorId');
        }else{

            /************************************************* K1 Case ******************************************/
            newDL.dataGroupIndicator = 'K1';//for all records sauf "passager"
            String methodPayment = (String)obj.get('PaymentMethod__c');
            if(methodPayment == EM012_Invoice.VIRMENT_PAYMENTMETHOD){
                newDL.partnerBank = '1' ;
            }else{
                newDL.partnerBank = null;
            }
            newDL.vendorNo = (String)obj.getSObject('Supplier__r').get('SupplierNumber__c');//??
        }

        //common mapping between K1 and K2
        newDL.item = String.valueOf(itemNum);
        newDL.itemText = (String)obj.get('Comment__c');//??
        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2 and empty for other grps
        newDL.referenceKey1 = null; //salesforceInvoice name or id ??
        newDL.paymentMethod = (String)obj.get('PaymentMethod__c');//List of values in SAP (wait for validation)??
        //newDL.paymentBlockKey //List of values in SAP (wait for validation)??
        
        Decimal montantTTC = 0;
        if(obj.getsObjectType() == Invoice__c.sObjectType){

            Invoice__c inv = (Invoice__c) obj;
            for( InvoiceLine__c invLine : inv.InvoiceLines__r ){
                Decimal htAmount = 0;
                Decimal tvaAmount = 0;
                if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                    htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                    htAmount = setFloorScale(htAmount);
                    if(invLine.TVACode__c != null){
                        tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                        tvaAmount = setFloorScale(tvaAmount);
                    }
                }
                montantTTC += ( htAmount + tvaAmount ) ;   
            }

        }else{//le cas de paiement technique
            Decimal htAmount = setFloorScale( (Decimal)obj.get('HTAmount__c') );
            Decimal tvaAmount = 0 ;
            if( obj.get('TVACode__c') != null ){
                tvaAmount = (htAmount * (Decimal)obj.getSObject('TVACode__r').get('VAT__c') )/100;
                tvaAmount = setFloorScale(tvaAmount);
            } 
            montantTTC = htAmount + tvaAmount;
        }

        //le cas d'avoir le ttc positif
        if(obj.getsObjectType() == Invoice__c.sObjectType && ((String)obj.get('RecordTypeId')) == RT_AvoirInvoice ){
            newDL.transactionCurrencyAmount = String.valueOf(setFloorScale(montantTTC)) ;
        }else{//les autres factures et paiemntTech negatif
            newDL.transactionCurrencyAmount = '-' + String.valueOf(setFloorScale(montantTTC)) ;//ttc??
        }
        //newDL.companyCurrencyAmount = ;//??
        newDL.termsOfPaymentKey = (String)obj.get('PaymentCondition__c');

        return setNullValueToRestOfDLs(newDL);        
    }

    @TestVisible
    public static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLs(Integer itemNum, Invoice__c inv, InvoiceLine__c invLine){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        Decimal htAmount = 0;
        Decimal tvaAmount = 0;
        if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
            htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
            htAmount = setFloorScale(htAmount);
            if(invLine.TVACode__c != null){
                tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                tvaAmount = setFloorScale(tvaAmount);
            }
        }
        Decimal montantTTC = ( htAmount + tvaAmount ) ;
        
        if(inv.RecordTypeId == RT_Avance){
            newDL.dataGroupIndicator = 'S';
            if( inv.Entity__r.EntityCode__c != null ){
                String entiteCode = inv.Entity__r.EntityCode__c;
                newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode);
                if(newDL.costCenter == null){
                    //Si il y a des pays (ou bien des entités) qui n'ont pas un centre de cout par default ,du cout on va prendre le centre de cout saisi dans la ligne 
                    newDL.costCenter = invLine.CostCenter__r.CostCenterCode__c; 
                }
            }
            //Compte comptable par défaut utilisé par pays pour les lignes avance
            if(inv.Country__c != null){
                String countryCode = inv.Country__c;
                newDL.glAccount = mapFixedValues.get('defaultGlAccountAvance_'+countryCode);
                if(newDL.glAccount == null){
                    newDL.glAccount = invLine.PurchaseFamilyCode__r.GeneralLedger__c;
                }
            }
        }else{
            if(invLine.AssetCode__c != null){
                newDL.dataGroupIndicator = 'A';
                newDL.assetNumber = invLine.AssetCode__r.immoCode__c;
                newDL.assetSubnumber = mapFixedValues.get('assetSubnumber');//0000
                //review : ???? par pays???
                newDL.glAccount = mapFixedValues.get('defaultGlAccount');//Compte comptable par défaut utilisé dans les lignes de type "A"
            }else {
                newDL.dataGroupIndicator = 'S';
                newDL.costCenter = invLine.CostCenter__r.CostCenterCode__c;
                newDL.glAccount = invLine.PurchaseFamilyCode__r.GeneralLedger__c;//Compte comptable dans Code famille achat       
            }
        }

        //common mapping between A and S
        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);
        if( inv.Contract__c != null && invLine.Type__c != null && invLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_AVANCE){
            String numContrat = inv.Contract__r.Name;//changer la desc pour la ligne de type avance dans une facture base contrat
            newDL.itemText = 'Avance à deduire (pour le contrat : '+numContrat+' )';
        }else{
            newDL.itemText = invLine.FullDescription__c;
        }

        newDL.vatCode = invLine.TVACode__r.VATCodeNumber__c;
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-' +referenceNum; //salesforceInvoice name or id ??


        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            if(htAmount != 0){
                newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(htAmount);//ht
            }else{newDL.taxBaseAmountInDocumentCurrency = '0';}

            if(tvaAmount != 0){
                newDL.taxAmountInDocumentCurrency = '-' + String.valueOf(tvaAmount);//montant tva
            }else{newDL.taxAmountInDocumentCurrency = '0';}

            if(montantTTC != 0){
                newDL.transactionCurrencyAmount = '-' + String.valueOf(montantTTC) ;//ttc
            }else{newDL.transactionCurrencyAmount = '0';}

        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency =String.valueOf(htAmount);//ht
            newDL.taxAmountInDocumentCurrency = String.valueOf(tvaAmount);//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantTTC) ;//ttc
        }

        //toCheck
        /* if(invLine.TVACode__r.Reclaimable__c == true){
            if(inv.RecordTypeId == RT_AvoirInvoice && invLine.HTAmount__c > 0 ){//le cas d'avoir
                newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(invLine.HTAmount__c);//ht
            }else{//les autre types de facture
                newDL.taxBaseAmountInDocumentCurrency =String.valueOf(invLine.HTAmount__c);//ht
            }
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = newDL.taxBaseAmountInDocumentCurrency ;//ttc = ht
        }else{
            //le cas d'avoir
            if(inv.RecordTypeId == RT_AvoirInvoice ){
                if(invLine.HTAmount__c != 0){
                    newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(invLine.HTAmount__c);//ht
                }else{newDL.taxBaseAmountInDocumentCurrency = '0';}
    
                if(invLine.VATAmount__c != 0){
                    newDL.taxAmountInDocumentCurrency = '-' + String.valueOf(invLine.VATAmount__c);//montant tva
                }else{newDL.taxAmountInDocumentCurrency = '0';}
    
                if(invLine.TTCAmount__c != 0){
                    newDL.transactionCurrencyAmount = '-' + String.valueOf(invLine.TTCAmount__c) ;//ttc
                }else{newDL.transactionCurrencyAmount = '0';}
    
            }else{//les autre types de facture
                newDL.taxBaseAmountInDocumentCurrency =String.valueOf(invLine.HTAmount__c);//ht
                newDL.taxAmountInDocumentCurrency = String.valueOf(invLine.VATAmount__c);//montant tva
                newDL.transactionCurrencyAmount = String.valueOf(invLine.TTCAmount__c) ;//ttc
            }
        } */

        
        return setNullValueToRestOfDLs(newDL);        
    }

     //CH03
    @TestVisible
    public static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLsCaisse_Cima(Integer itemNum, Invoice__c inv, InvoiceLine__c invLine){
         WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
         Decimal htAmount = 0;
         Decimal tvaAmount = 0;
         if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
             htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
             htAmount = setFloorScale(htAmount);
             if(invLine.TVACode__c != null){
                 tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                 tvaAmount = setFloorScale(tvaAmount);
             }
         }
         Decimal montantTTC = ( htAmount + tvaAmount ) ;
 
         if(invLine.AssetCode__c != null){
             newDL.dataGroupIndicator = 'A';
             newDL.assetNumber = invLine.AssetCode__r.immoCode__c;
             newDL.assetSubnumber = mapFixedValues.get('assetSubnumber');//0000
             newDL.glAccount = mapFixedValues.get('defaultGlAccount');//Compte comptable par défaut utilisé dans les lignes de type "A"
         }
         else {
             newDL.dataGroupIndicator = 'S';
             newDL.costCenter = invLine.CostCenter__r.CostCenterCode__c;
              //Compte caisse par défaut utilisé par pays pour les factures caisse
             if(inv.Country__c != null){
                 String countryCode = inv.Country__c;
                 newDL.glAccount = mapFixedValues.get('defaultGlAccountCaisse_'+countryCode);
                 if(newDL.glAccount == null){
                     newDL.glAccount = invLine.PurchaseFamilyCode__r.GeneralLedger__c;
                 }
             }        
         }
         
         newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
         newDL.item = String.valueOf(itemNum);
 
         newDL.vatCode = invLine.TVACode__r.VATCodeNumber__c;
         String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
         //newDL.referenceKey1 = inv.Name + '-' +referenceNum; //salesforceInvoice name or id ?
         newDL.referenceKey1 = inv.Name + '-CSS-' +referenceNum; //salesforceInvoice name or id ?
 
         newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(htAmount);//ht
         newDL.taxAmountInDocumentCurrency = String.valueOf(tvaAmount);//montant tva
         newDL.transactionCurrencyAmount = '-' + String.valueOf(montantTTC) ;//ttc
 
        return setNullValueToRestOfDLs(newDL);      
    }
     //CH03

    @TestVisible
    public static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLCaseOfWT(Integer itemNum, List<WR005_ResponseU3Wrapper.DL_Wrapper> listDL , SupplierEntity__c suppEnt){
        
        Decimal montantHT = 0;
        for(WR005_ResponseU3Wrapper.DL_Wrapper dl : listDL ){//tqt pas! on parcours meme le dl de type k1/k2 car montantHt est tjrs null dans ce cas
            if( dl.taxBaseAmountInDocumentCurrency != null ){
                montantHT += math.abs(Decimal.valueOf(dl.taxBaseAmountInDocumentCurrency));
            }
        }

        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(null);
        newDL.dataGroupIndicator = 'WT';
        newDL.item = String.valueOf(itemNum);
        newDL.indicatorForWithholdingTaxType = suppEnt.WHTType__c ;
        newDL.withholdingTaxCode = suppEnt.WHTCode__c;
        newDL.withholdingTaxBaseAmount = String.valueOf(montantHT) ;
        newDL.withholdingTaxAmount = '0';
        
        return setNullValueToRestOfDLs(newDL);        
    }
}