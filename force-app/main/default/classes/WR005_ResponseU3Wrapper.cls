/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description
 */
global with sharing class WR005_ResponseU3Wrapper {

    global FH_Wrapper FH;
    global List<Error> Errors;

    global WR005_ResponseU3Wrapper(){
        this.FH = new FH_Wrapper();
    }

    global WR005_ResponseU3Wrapper(List<Error> errors){
        this.Errors = errors;
    }

    //errorClass
    global class Error{
        global String codeError;
        global String msgError;

        global Error(String codeError,String msgError){
            this.codeError = codeError ;
            this.msgError = msgError ;
        }
    }

    //Header Content ( File header)
    global class FH_Wrapper{
        global String recordTypeIndicator {get; set;}//Fixed value == 'FH'
        global String feederCode {get; set;}//Selection from Value List eg. '01' ??
        global String feederCountryCode {get; set;}//Selection from Value List eg. IT  ??
        global String copernicInterfaceNumber {get; set;}//Selection from Value List  eg. 003 ??
        global String fileSendingDate {get; set;}//It should match the date on the file name et respecte le forma date (YYYYMMdd)??

        global String countOfDataRecords {get; set;}//SUM( DH +SUM(DL) )
        global String countOfDocumentHeaders {get; set;}//Sum(DH)
        global String totalAmountOfLines {get; set;}//sum of the asolute value of the  (Transaction Currency Amount ) field
        global String totalAmountForCreditSign {get; set;}//sum of the  (Transaction Currency Amount ) field with the minus sign
        global String totalAmountForDebitSign {get; set;}//sum of the  (Transaction Currency Amount ) field without the minus sign

        //list of document headers
        global List<DH_Wrapper> DH {get; set;}


        global FH_Wrapper(){
            this.recordTypeIndicator = 'FH';
            DateTime d = Date.Today() ;
            this.fileSendingDate = d.format('YYYYMMdd');
        }
    }

    //Body Content (Document Header)
    global class DH_Wrapper {
        global String recordTypeIndicator {get; set;}//Fixed value == 'DH'

        /*
          Mandatory   = 'Yes'
          Description = 'SAP document type.'
          Exp         = 'KT' 
        */
        global String documentType {get; set;}

        /*
          Mandatory   = 'Yes'
          Description = 'Texte d'en-tête du document. Il s'agit de la clé de référence du document de la LIL pour identifier un document unique. 
                          Elle se compose de 2 positions pour le feeder / 6 positions pour la date et 8 positions pour un numèro de document sequentiel generé par la LIL.'
          Exp         = 'Landon50AXA' 
        */
        global String headerText {get; set;}

        /*
          Mandatory   = 'Yes'
          SObject   = 'Invoice__c'
          SField    = 'SupplierInvoiceNumber__c' (length 255 ??? )
          Description = 'N° pièce de reference.  N° de la facture originale du fournisseur' (length : 16)
                         'Original vendor invoice number  (*)'
          Exp         = '5020031930609530' 
        */
        global String referenceKey {get; set;}

        /*
          Mandatory   = 'No'
          Description = 'Groupe de ledgers (Grand-Livre).
                        NB: Les écritures ne sont pas autorisés sur les comptes généraux dans les comptes individuels qui sont ouverts au lettrage. 
                        Si vous n'avez pas encore effectué d'écritures sur ces comptes et si le compte doit être utilisé pour la clôture,
                        désactivez l'indicateur "Ouvert au lettrage" dans les données de societés pour le compte générale. 
                        A utiliser uniquement pour les nouveaux comptes généreaux.'
        */
        global String ledgerGroup {get; set;}

        /*
          Mandatory   = 'Yes'
          Description = 'Code societé'
          Exp         = 'GB41' 
        */
        global String companyCode {get; set;}

        /*
          Mandatory   = 'Yes'
          Description = 'Date comptable de la pièce' 
                         'accounting posting date'
          Exp         = '20200319' 
        */
        global String postingDate {get; set;}//respecter le format de date "YYYYMMdd"

        /*
          Mandatory   = 'Yes'
          Description = 'Date de document / Date pièce'
          SObject   = 'Invoice__c'
          SField    = 'InvoiceDate__c'  
          Exp         = '20200318' 
        */
        global String documentDate {get; set;}//respecter le format de date "YYYYMMdd"

        /*
          Mandatory   = 'No'
          Description = '"Date de conversion": Lorsque ce champ est rempli, le montant sera converti avec le taux de change basé sur cette date 
                          et non sur la base des données comptables. La date de traduction a une priorité plus élevée, 
                          suivie de la date comptable pour les conversions des taux de change.' 
          Exp         = '20200318' 
        */
        global String translationDate {get; set;}//respecter le format de date "YYYYMMdd"
        
        /*
          Mandatory   = 'Yes'
          Description = 'Devises'
                         'Document Currency Code'
          SObject   = 'Invoice__c'
          SField    = 'CurrencyIsoCode' 
          Exp         = 'GBP' 
        */
        global String transactionOrDocumentCurrencyCode {get; set;}
        
        /*
          Mandatory   = 'Yes'
          Description = 'Devise societé'
                        'Company's local Currency Code' 
          SObject   = 'Invoice__c'
          SField    = 'Supplier__r.CurrencyIsoCode' 
          Exp         = 'GBP' 
        */
        global String companyCurrencyCode {get; set;}//Company's local Currency Code
        
        //list of document lines
        global List<DL_Wrapper> DL {get; set;}

        global DH_Wrapper(){
            this.recordTypeIndicator='DH';
        }

        /* 
            ========Rule ?? ======== 
            *If the Transaction/Document Currency Code and  Company Currency Code have the same value,
            then we need to provide value in the Company Currency Code related fields in DH and DL. 
        */
    }
    
    //Body Content (Document Line)
    global class DL_Wrapper {
        /*  ======================= SOME RULES :===========================
           I/ Each DL line begins with a record type indicator. 
              For the sake of ease of technical handling, the posting line items have been categorized as per following Groups: 
                K1: Normal Vendor  
                K2: Onetime Vendor  
                S: GL Posting
                A:  Asset Acquisition  
                T: GL Tax Posting           
                WT: Witholding Tax Posting
           
           II/ The record type indicators that are allowed to be posted in this interface are K1, K2, WT and S. 
                Each document will consist of one K line followed by one or more S line
                In the table below, the document line item are categorized as per above groups, indicating which fields are applicable for which groups.
            
           III/ *The contents of Mandatory column is only relevant within the context of what you select in Data Group Column. 
                 When a field is Mandatory for one group and at the same time being optional for another group,
                 please read additional information column for more information/calrification 
        */

        global String recordTypeIndicator {get; set;}//Fixed value == 'DL' 
        
        /*
          Mandatory   = 'Y'
          DataType    = 'All grps'
          Description = 'Numéro du poste dans la pièce comptable'
          Exp         = '1' 
        */
        global String item {get; set;}

        /*
          Mandatory   = 'Y'
          DataType    = 'All grps'
          Description = 'value from value list (S, K1, K2, WT,T), is a flag to distinguish different kinds of line item postings.'
          Exp         = 'K2' 
        */
        global String dataGroupIndicator {get; set;}
        
        /*
          Mandatory   = 'Y'
          DataType    = 'S'
          Description = 'GL Account No. For Assets it depends on asset class/provided by CDIL'
        */
        global String glAccount {get; set;}
        
        /*
          Mandatory   = 'No'
          DataType    = 'A,S,K1,K2'
          Description = 'Texte du poste'
          Exp         = 'Landon50AXA' 
        */
        global String itemText {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'S'
          SObject     = 'InvoiceLine__c'
          Sfield      = 'CostCenter__r.CostCenterCode__c'
          Description = 'Centre de coût: Sur le compte de charge, le centre de coût ou l'ordre interne sont obligatoires'
                        'On expense account, Cost center or Internal order are mandatory'
        */
        global String costCenter {get; set;}
        
        /*
          Mandatory   = 'No'
          DataType    = 'S'
          Description = 'Numèro d'ordre interne: Sur le compte de charge, le centre de coût ou l'ordre interne sont obligatoires'
                        'On expense account, Cost center or Internal order are mandatory'
        */
        global String internalOrder {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'S'
          Description = 'Domaine d'activité: Si le centre de coût /ordre interne sont rempli, ce champ doit rester vide.'
                        'If cost center/internal order is filled in, this field should be empty'
        */
        global String businessArea {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'S'
          Description = 'Centre de profit: Si le centre de coût /ordre interne sont rempli, ce champ doit rester vide.'
                        'This field is optional for usage by countries that want to use it else It can be left empty. 
                          If cost center/internal order is filled in, this field should be empty'
        */
        global String profitCenter {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'S'
          Description = 'Segment pour reporting sectoriel: Sauf si un centre de coûts / ordre interne / centre de profit est saisi -> dans ce cas, ce champ doit rester vide'
                        'Except if a cost center/internal order/profit center is entered -> in that case it should remain empty'
        */
        global String segment {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'A,S'
          Description = 'Numèro d'affectation : Ce champ peut être utilisé pour le lettrage'
        */
        global String assignment {get; set;}        

        /*
          Mandatory   = 'No'
          DataType    = 'A,S'
          SObject     = 'InvoiceLine__c'
          SField      = 'TVACode__r.VATCodeNumber__c' (exp 'V0' , 'V10')??
          Description = 'Code TVA sur Chiffres d'Affaires: Ce champ doit rester vide pour
                           les comptes de bilan et obligatoire pour les comptes de charges'
                        'Empty if it is a BS account, mandatory for a expense account' //??? (lenght 2)
        */
        global String vatCode {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'S,K1,K2'
          Description = 'Type de flux'
          Exp         = 'F15'
        */
        global String transactionType {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'A,S,K1,K2'
          Description = 'Clé de réfrence du partenaire'
          Exp         = 'Landon50AXA'
        */
        global String referenceKey1 {get; set;}  

        /*
          Mandatory   = 'No'
          DataType    = 'A,S,K1,K2'
          Description = 'Clé de réfrence du partenaire'
          Exp         = 'TP0009934'
        */
        global String referenceKey2 {get; set;}  

        /*
          Mandatory   = 'No'
          DataType    = 'A,S,K1,K2'
          Description = 'Clé de réfrence du poste'
          Exp         = 'TP0009934'
        */
        global String referenceKey3 {get; set;}  

        /*
          Mandatory   = '--'
          DataType    = 'A'
          Description = 'Numèro principal d'immobilisation: A laisser vide pour les paiements techniques'
        */
        global String assetNumber {get; set;}  

        /*
          Mandatory   = '--'
          DataType    = 'A'
          Description = 'Numèro subsidiaire d'immobilisation: A laisser vide pour les paiements techniques'
        */
        global String assetSubnumber {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'K1,K2'
          Description = 'id fournisseur' // Account Number of Vendor or Creditor (lenght : 10)
          EXp         = '2000000001'
        */
        global String vendorNo {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K1,K2'
          Description = 'Date de référence pour le calcul de la date d'écheance'
        */
        global String baselineDateForDueDateCalculation  {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K1,K2'
          Description = 'Clé des conditions de paiement: Obligatoire pour les fournisseurs occasionnels et optionnel pour les fournisseurs standards.'
                         'It is Mandatory for One Time Vendor and Optional for Standard vendor'
          EXp         = '1'
        */
        global String termsOfPaymentKey {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K1,K2'
          SObject     = 'Invoice__c'
          SField      = 'PaymentMethod__c' ?????
          Description = 'Methodes de paiement: ==> Clé des conditions de paiement:
                            Obligatoire pour les fournisseurs occasionnels et optionnel pour les fournisseurs standards.
                            Pour les fournisseurs occasionnels, si la methode de paiement est par chèques (C ou S),
                             il faut remplir tous les champs d'adresse pour le virement bancaire (F ou T) et remplir tous les détails bancaires'

                        'It is Mandatory for One Time Vendor and Optional for Standard vendor. For One time vendor, If the payment method is cheque (C or S), 
                            please fill all the address detail fields else for Bank transfer (F or T), please fill all the bank details.'
          EXp         = 'T'
        */
        global String paymentMethod {get; set;}
        
        /*
          Mandatory   = 'No'
          DataType    = 'K1,K2'
          Description = 'Clé de blocage de paiement'
                         Possible values:
                            1. "": Free for payment;
                            2. " * ": Skip account;
                            3. " A ": Locked for payment;
                            4. " B ": Blocked for payment;
                            5. " I ": CML:InvestorContract;
                            6. " M ": Customer verification;
                            7. " N ": Postprocess inc.pmnt;
                            8. " P ": Payment request;
                            9. "
        */
        global String paymentBlockKey {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K1,K2'
          Description = 'Partenaire de crédit bancaire (Banque société)' // 'AXA local house bank'
        */
        global String bankCreditPartner {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K1'
          Description = 'Banque partenaire'
        */
        global String partnerBank {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.SupplierTitle__c'???
          Description = 'Titre de fournisseur'
                         'One time vendor data'
          Exp         = 'M'
        */
        global String vendorTitle {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'K2'
          Description = 'Nom Fournisseur 1'
                         'One time vendor data'
          Exp         = 'YYYYYYYYYY'
        */
        global String vendorName1 {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          Description = 'Nom Fournisseur 2'
                         'One time vendor data'
        */
        global String vendorName2 {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          Description = 'Nom Fournisseur 3'
                         'One time vendor data'
        */
        global String vendorName3 {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          Description = 'Nom Fournisseur 4'
                         'One time vendor data'
        */
        global String vendorName4 {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.BillingStreet' ?????
          Description = 'Rue du fournisseur'
                         'One time vendor data. Mandatory for PaymentMethod=Cheque'
          Exp         = '180 XXXXXXXX'                         
        */
        global String vendorStreet {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.BillingCity' ?????
          Description = 'Ville du frournisseur'
                         'One time vendor data. Mandatory for PaymentMethod=Cheque'
        */
        global String vendorCity {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          Description = 'Boite postale du fournisseur'
                         'One time vendor data.'
          Exp         = 'SK11 8WE'
        */
        global String vendorPoBox {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.BillingPostalCode' ?????
          Description = 'Code postal du fournisseur'
                         'One time vendor data. Mandatory for PaymentMethod=Cheque'
          Exp         = 'GB'
        */
        global String vendorPostalCode {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.Country' ?????
          Description = 'Pays du fournisseur'
                         'Only mandatory for K2 lines'
        */
        global String vendorCountry {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.Billingstate' ?????
          Description = 'Region du fournisseur'
                         'One time vendor data'
        */
        global String vendorRegion {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          Description = 'N° Siret du fournisseur'
                         'One time vendor data'
        */
        global String vendorTaxNumber1 {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          Description = 'N° Siret du fournisseur'
                         'One time vendor data'
        */
        global String vendorTaxNumber2 {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.IBANCode__c' ?????
          Description = 'IBAN fournisseur'
                         'One time vendor data. Mandatory for PaymentMethod=Bank Transfer'
          Exp         = '78658460'
        */
        global String vendorIban {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.AccountNumber__c' ?????
          Description = 'NUM Compte bancaire du fournisseur'
                         'One time vendor data. Mandatory for PaymentMethod=Bank Transfer'
          Exp         = '309990'
        */
        global String vendorBankAccount {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.BankKey__c' ?????
          Description = 'Clé bancaire du frournisseur'
                         'One time vendor data. Mandatory for PaymentMethod=Bank Transfer'
          Exp         = 'GB'
        */
        global String vendorBankKey {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.BankCountry__c' ?????
          Description = 'Clé du pays de la banque du fournisseur'
                         'One time vendor data. Mandatory for PaymentMethod=Bank Transfer'
        */
        global String vendorBankCountryKey {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          SObject     = 'Invoice__c'
          SField      = 'Supplier__r.ControlKey__c' ?????
          Description = 'Clé de contrôle bancaire du fournisseur'
                         'One time vendor data.'
        */
        global String vendorBankControlKey {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'K2'
          Description = 'N° du registre TVA du fournisseur'
                         'One time vendor data.'
        */
        global String vendorVATRegNumber {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'WT'
          Description = 'Indicateur du type de la retenue à la source'
                         'Indicator for withholding tax type '
        */
        global String indicatorForWithholdingTaxType {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'WT'
          Description = 'Code de la retenue à la source'
                         'Withholding tax code'
        */
        global String withholdingTaxCode {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'WT'
          Description = 'Montant de base de la retenue à la source'  ===> type (Currency = 13,2 decimal ??)
                         'Withholding Tax Base Amount (Document Currency) '
        */
        global String withholdingTaxBaseAmount {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'WT'
          Description = 'Montant de la retenue à la source'  ===> type (Currency = 13,2 decimal ??)
                         'Withholding Tax Amount (Document Currency) '
        */
        global String withholdingTaxAmount {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'A,S'
          Description = 'Montant de la base d'imposition dans la devise du document ===> type (Currency = 13,2 decimal ??)
                         'Tax Base Amount for Tax posting purpose (mandatory if VAT code is provided)'
        */
        global String taxBaseAmountInDocumentCurrency {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'A,S'
          Description = 'Montant de la taxe dans la devise du document ===> type (Currency = 13,2 decimal ??)
                         'Tax Amount for Tax posting purpose (mandatory if VAT code is provided)'
          Exp         = '-50.00'
        */
        global String taxAmountInDocumentCurrency {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'A,S,K1,K2,T'
          Description = 'Montant en devise pièce ===> type (Currency = 13,2 decimal ??)
                         'Document Amount'
        */
        global String transactionCurrencyAmount {get; set;}

        /*
          Mandatory   = 'No'
          DataType    = 'A,S,K1,K2'
          Description = 'Montant en devise interne ===> type (Currency = 13,2 decimal ??)
                         'Document Amount'
          Exp         = 'GTPSSAP_AC'
        */
        global String companyCurrencyAmount {get; set;}

        /*
          Mandatory   = 'Yes'
          DataType    = 'A,S,K1,K2'
          Description = 'ios contry code (2 characters) or data destination code(8 characters)'
                         'Data flow origin : ISO country code - 2 characters ||Data distinction code - 8 characters'
          Exp         = 'GTPSSAP_AC'
        */
        global String dataFlwo {get; set;}
        

        global DL_Wrapper(String dataFlwo){
            this.recordTypeIndicator='DL';
            this.dataFlwo = dataFlwo;
        }
    }
}


/* 
    ****************************** Facture RecordTypes :***************************
    1/Avance
    2/Avoir
    3/Facture base Bon de Commande
    4/Facture base Contrat
    5/Facture caisse
    6/Facture No PO
    7/Facture scan

    ET Paiement Techniques!
    ***************************** Group DL  ********************************************
      K1: Normal Vendor  
      K2: Onetime Vendor  
      S: GL Posting
      A:  Asset Acquisition  
      T: GL Tax Posting           
      WT: Witholding Tax Posting
*/