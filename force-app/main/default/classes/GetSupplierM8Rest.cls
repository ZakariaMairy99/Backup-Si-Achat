/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description
 */
@RestResource(urlMapping='/suppliers/*')
global with sharing class GetSupplierM8Rest {
   
    private final static Map<String,String> mapFixedValues = EM040_InterfaceParameterMdt.getMapByInterfaceName(new Set<String>{'M8'});

    @HttpPost
    global static WR007_ResponseM8Wrapper getFiltredSuppliers() {
        System.debug('***************************************============ getFiltredSuppliers ============***************************************');
        WR006_RequestM8Wrapper requestRecord = (WR006_RequestM8Wrapper) JSON.deserialize(RestContext.request.requestBody.toString(), WR006_RequestM8Wrapper.class);
        
        List<WR007_ResponseM8Wrapper.Error> errors = checkRequest(requestRecord);
        if(errors.size() > 0){
            return new WR007_ResponseM8Wrapper(errors);
        }

        WR007_ResponseM8Wrapper resp = new WR007_ResponseM8Wrapper();

        //Set FH Fixed Values In the 2 Files
        resp.WhtFlatFile.FH.feederCode = mapFixedValues.get('feederCode');//'SF'
        resp.WhtFlatFile.FH.copernicInterfaceNumber = mapFixedValues.get('copernicInterfaceNumber');//'MA2'
        resp.WhtFlatFile.FH.countryCode = mapFixedValues.get('countryCode');//'MA'
        resp.BankFlatFile.FH.feederCode = mapFixedValues.get('feederCode');//'SF'
        resp.BankFlatFile.FH.copernicInterfaceNumber = mapFixedValues.get('copernicInterfaceNumber');//'MA2'
        resp.BankFlatFile.FH.countryCode = mapFixedValues.get('countryCode');//'MA'

        Integer countOfTotalRecords = 0 ;
        List<WR007_ResponseM8Wrapper.DH_Wrapper> listDH = new List<WR007_ResponseM8Wrapper.DH_Wrapper>();
        List<WR007_ResponseM8Wrapper.BC_Wrapper> listBC = new List<WR007_ResponseM8Wrapper.BC_Wrapper>();
        List<Account> lstSuppliers = EM001_Account.getListWithSupplierEntitiesByFilters(getSoqlFilter(requestRecord));

        //System.debug('***************************************============ ListAccounts ============***************************************');
        for(Account acc : lstSuppliers){
            List<WR007_ResponseM8Wrapper.DL_Wrapper> listDL = new List<WR007_ResponseM8Wrapper.DL_Wrapper>();
            
            //********************  fill the first file **********************
            WR007_ResponseM8Wrapper.DH_Wrapper newDH = whtFileMappingDH(acc);

            for(SupplierEntity__c suppEnt : acc.SupplierEntities__r){
                WR007_ResponseM8Wrapper.DL_Wrapper newDL = whtFileMappingDL(acc , suppEnt);
                listDL.add(newDL);
                countOfTotalRecords++;
            }
            newDH.DL=listDL;
            listDH.add(newDH);

            //********************  fill the second file **********************
            if(acc.BankKey__c != null && acc.BankKey__c != '' && acc.AccountNumber__c != null && acc.AccountNumber__c != ''){
                WR007_ResponseM8Wrapper.BC_Wrapper newBC = bankFileMappingBC(acc);
                listBC.add(newBC);
            }
        }

        if(listDH.size() > 0){
            resp.WhtFlatFile.FH.DH = listDH;
            resp.WhtFlatFile.FH.countOfDocuments = String.valueOf(listDH.size()); 
            resp.WhtFlatFile.FH.countOfTotalRecords = String.valueOf(listDH.size() + countOfTotalRecords + 1); 
        }else{
            resp.WhtFlatFile.FH.countOfDocuments = '0';
            resp.WhtFlatFile.FH.countOfTotalRecords = '1'; 
        }

        if(listBC.size() > 0){
            resp.BankFlatFile.FH.BC=listBC;
            resp.BankFlatFile.FH.countOfDocuments = String.valueOf(listBC.size()); 
            resp.BankFlatFile.FH.countOfTotalRecords = String.valueOf(listBC.size()+1); 
        }else{
            resp.BankFlatFile.FH.countOfDocuments = '0';
            resp.BankFlatFile.FH.countOfTotalRecords = '1'; 
        }

        //update les fournisseurs envoyer a SAP (le field TECH_SendedToSap=true et TECH_SapSentDateSupplier=today)
        //updateSuppliersSendedToSAP(lstSuppliers);
        
        return resp;
    }

    @TestVisible
    private static List<WR007_ResponseM8Wrapper.Error> checkRequest( WR006_RequestM8Wrapper requestRecord ) {
        List<WR007_ResponseM8Wrapper.Error> errors = new List<WR007_ResponseM8Wrapper.Error>();
        if(requestRecord.fromDate == null || requestRecord.fromDate == '' ){
            //Error Code : 0001  
            WR007_ResponseM8Wrapper.Error err = new WR007_ResponseM8Wrapper.Error('0001',String.format(Label.RestEmptyFieldErrorMsg, new List<String>{'fromDate'})); 
            errors.add(err);
        }else{
            try{
                DateTime dt = Datetime.valueOf(requestRecord.fromDate);
            }catch(Exception e){
                //Error Code : 0002
                WR007_ResponseM8Wrapper.Error err = new WR007_ResponseM8Wrapper.Error('0002',String.format(Label.RestInvalidDateErrorMsg, new List<String>{'fromDate'})); 
                errors.add(err);
            }
        }

        return errors;
    }

    private static String getSoqlFilter(WR006_RequestM8Wrapper requestFilter){
        List<String> filterLst = new List<String>();
        DateTime dt = Datetime.valueOf(requestFilter.fromDate);
        
        filterLst.add('TECH_SendedToSap__c = false' );
        filterLst.add('IsFournisseurCaisse__c = false');
        filterLst.add('Status__c =\''+EM001_Account.STATUS_VALIDE+'\'');
        filterLst.add('RecordTypeId !=\''+EM001_Account.RT_PassengerSupplier+'\'');
        filterLst.add('LastModifiedDate >= '+dt.format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));

        return String.join(filterLst, ' AND ' );
    }

    @TestVisible
    private static WR007_ResponseM8Wrapper.DH_Wrapper whtFileMappingDH(Account acc){
        //See qsts in responseDH ??
        WR007_ResponseM8Wrapper.DH_Wrapper newDH = new WR007_ResponseM8Wrapper.DH_Wrapper();
        
        //Set DH fixed Values
        newDH.vendorAccountGroup = mapFixedValues.get('vendorAccountGroup');//'ZMA1'

        newDH.vendorID = acc.SupplierNumber__c;//Validation de format à respecter (IKRAM et FAHD) ??
        newDH.title = acc.Gender__c;//List of values in SAP (wait for validation) ??
        newDH.country = acc.BillingCountryCode__c;
        newDH.name = acc.Name;
        newDH.parentCompany = acc.Parent.Name;
        newDH.otherName = acc.OtherName__c;
        newDH.city = acc.BillingCity;
        //newDH.poBox = ;//??
        //newDH.poBoxPostalCode = ;//??
        newDH.postalCode = acc.BillingPostalCode;//??
        //newDH.region = acc.Billingstate;
        newDH.street = acc.BillingStreet;
        
        if(acc.SupplierLanguage__c != null && acc.SupplierLanguage__c.contains('FR')){
            newDH.language = 'FR';
        }else if(acc.SupplierLanguage__c != null && acc.SupplierLanguage__c != ''){
            newDH.language = acc.SupplierLanguage__c.split(';').get(0);
        }
        
        newDH.phone = (String) acc.Phone;//free text (wait for validation) ??
        newDH.fax = (String) acc.Fax;
        //newDH.tradingPartner = ;//remplie dans le cas de l’inter-company et vide dans les autres cas ?? 
        if(acc.Country__c == 'MA'){
            newDH.taxNumber1 = acc.PatentNumber__c;
            newDH.taxNumber2 = acc.RC__c ;
            newDH.taxNumber4 = String.valueOf(acc.CommonCompanyIdentifier__c);
        }
        newDH.profession = acc.Industry;
        //get les 10 premiers chars de recortypeName apres le mot 'Fournisseur'
        newDH.sortField = acc.RecordType.Name.replaceFirst('Fournisseur ', '');
        if(newDH.sortField.Length()>10){
            newDH.sortField = newDH.sortField.substring(0,10);
        }

        //null values
        newDH.tvaNumber = null;
        newDH.region = null;//car There are no regions created in SAP for country MA (3char)
        newDH.isrNumber = null;
        newDH.groupKey = null;
        newDH.usualName = null;
        newDH.district = null;
        newDH.poBox = null;
        newDH.poBoxPostalCode = null;
        newDH.tradingPartner = null;
        newDH.soleProprieter = null;
        newDH.placeOfBirth = null;
        newDH.dateOfBirth = null;
        newDH.sex = null;
        newDH.poBoxCity = null;
        newDH.nameOfRepresentative = null;
        newDH.alternativePayee = null;
        
        return newDH;        
    }

    @TestVisible
    private static WR007_ResponseM8Wrapper.DL_Wrapper whtFileMappingDL(Account acc ,SupplierEntity__c suppEnt){
        WR007_ResponseM8Wrapper.DL_Wrapper newDL =new WR007_ResponseM8Wrapper.DL_Wrapper();
        newDL.companyCode = suppEnt.Entity__r.EntityCode__c ;//??
        
        newDL.paymentTerms = acc.PaymentTerms__c;
        //newDL.clerk = ;//Nom du contact chez fournisseur (textField) ??
        //newDL.accountMemo = ;//téléphone  du contact chez fournisseur (text Field) ??
        //newDL.remitAdviceEmail = ;//check IKRAM ??
        newDL.paymentMethod = acc.MethodOfPayment__c;//List of values in SAP (wait for validation) au niveau de fournisseur??
        
        if(suppEnt.WHTCode__c != null){
            newDL.whtCode = suppEnt.WHTCode__c;
            newDL.whtType = suppEnt.WHTType__c;
            newDL.subjectToWht = mapFixedValues.get('subjectToWht') ;// 'X'
            newDL.whtCountry = suppEnt.WHTCountry__c;
        }
        
        //Null values
        newDL.recipientType = null;
        newDL.whtNumber = null;
        newDL.exemptionNumber = null;
        newDL.exemptionRate = null;
        newDL.exemptionBeginDate = null;
        newDL.exemptionEndDate = null;
        newDL.exemptionReason = null;
        newDL.clerk = null;
        newDL.accountMemo = null;
        newDL.remitAdviceEmail = null;
        newDL.ediFlag = null;
        newDL.previousAccountNumber = null;

        return newDL;
    }

    @TestVisible
    private static WR007_ResponseM8Wrapper.BC_Wrapper bankFileMappingBC(Account acc){
        //See qsts in responseBC ??
        WR007_ResponseM8Wrapper.BC_Wrapper newBC =new WR007_ResponseM8Wrapper.BC_Wrapper();
        newBC.vendorID = ObjectUtils.deleteWhiteSpaces(acc.SupplierNumber__c);//Validation de format à respecter (IKRAM et FAHD) ??
        newBC.country = acc.BankCountry__c;
        newBC.bankId = ObjectUtils.deleteWhiteSpaces(acc.BankKey__c);// in SAP lenght=15 ,but in salesforce we have just 4 caracters (exp "2257")??
        newBC.accountNumber = ObjectUtils.deleteWhiteSpaces(acc.AccountNumber__c);// ??
        newBC.controlKey = ObjectUtils.deleteWhiteSpaces(acc.ControlKey__c);// ??
        newBC.bankDetails = acc.BankDetail__c;
        newBC.accountHolder = acc.AccountHolder__c;
        newBC.iban = ObjectUtils.deleteWhiteSpaces(acc.IBANCode__c);
        newBC.bankName = acc.BankName__c;
        newBC.numberInCollection = acc.TECH_NumberInCollection__c;

        return newBC;
    }

    //update les fournisseurs envoyer a SAP (le field TECH_SendedToSap=true et TECH_SapSentDateSupplier=today)
    private static void updateSuppliersSendedToSAP(List<Account> lstSuppliers) {
        if(lstSuppliers != null && lstSuppliers.size() > 0 ){
            for(Account acc : lstSuppliers){
                acc.TECH_SendedToSap__c = true;
                acc.TECH_SapSentDateSupplier__c = System.today();
            }
    
            ObjectUtils.updateByPassingValidation(lstSuppliers);
        }
    }

}