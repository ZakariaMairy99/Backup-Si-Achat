/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description
 */
global with sharing class WR007_ResponseM8Wrapper {

    global WhtFlat_Wrapper WhtFlatFile;  //first file
    global BankFlat_Wrapper BankFlatFile; //second file
    global List<Error> Errors;

    global WR007_ResponseM8Wrapper(){
        this.WhtFlatFile = new WhtFlat_Wrapper();
        this.BankFlatFile = new BankFlat_Wrapper();
    }
    global WR007_ResponseM8Wrapper(List<Error> errors){
        this.Errors = errors;
    }

    //WhtFlat file
    global class WhtFlat_Wrapper{
        global FH_Wrapper FH;  

        global WhtFlat_Wrapper(){
            this.FH = new FH_Wrapper();
        }
    }

    //BankFlat file
    global class BankFlat_Wrapper{
        global BankFH_Wrapper FH;        
        
        global BankFlat_Wrapper(){
            this.FH = new BankFH_Wrapper();
        }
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

    /* *********************     WHT Inbound-Flat file Classes  ************************* */    
    
    //Header Content ( File header)
    global class FH_Wrapper{
        global String recordType {get; set;}//Fixed value == 'FH'
        global String feederCode {get; set;}//Fixed value == 'SF'
        global String countryCode {get; set;}//from the request
        global String copernicInterfaceNumber {get; set;}
        global String sendingDate {get; set;}

        global String countOfTotalRecords {get; set;}//SUM( DH +SUM(DL) )
        global String countOfDocuments {get; set;}//Sum(DH)
        global String totalAmountOfLines {get; set;}
        global String totalAmountOfDebit {get; set;}
        global String totalAmountOfCredit {get; set;}

        //list of document headers
        global List<DH_Wrapper> DH {get; set;}

        global FH_Wrapper(){
            this.recordType = 'FH';
            this.totalAmountOfLines = '0';
            this.totalAmountOfDebit = '0';
            this.totalAmountOfCredit = '0';
            DateTime d = Date.Today() ;
            this.sendingDate = d.format('YYYYMMdd');
        }
    }

    //Body Content (Document Header)
    global class DH_Wrapper {
        global String recordTypeIndicator {get; set;}//Fixed value == 'DH'
        global String vendorID {get; set;}//ID Fournisseur
        global String title {get; set;}
        global String isrNumber {get; set;}
        global String groupKey {get; set;}
        global String country {get; set;}
        global String name {get; set;}
        global String usualName {get; set;}
        global String parentCompany {get; set;}
        global String otherName {get; set;}
        global String city {get; set;}
        global String district {get; set;}
        global String poBox {get; set;}
        global String poBoxPostalCode {get; set;}
        global String postalCode {get; set;}
        global String region {get; set;}
        global String street {get; set;}
        global String sortField {get; set;}
        global String language {get; set;}
        global String phone {get; set;}
        global String fax {get; set;}
        global String tradingPartner {get; set;}
        global String tvaNumber {get; set;}
        global String soleProprieter {get; set;}//Denotes a natural person (true or false)
        global String taxNumber1 {get; set;}
        global String taxNumber2 {get; set;}
        global String placeOfBirth {get; set;}
        global String dateOfBirth {get; set;}
        global String sex {get; set;}
        global String poBoxCity {get; set;}
        global String profession {get; set;}
        global String taxNumber4 {get; set;}
        global String nameOfRepresentative {get; set;}
        /*  4 digits key that SAP will create specifically for the vendor comming from salesforce 
             expl : For UK : « ZUK1» ,So it’s a fixed value we can use ZMA1      
        */
        global String vendorAccountGroup {get; set;}
        global String alternativePayee {get; set;}

        //list of document lines
        global List<DL_Wrapper> DL {get; set;}

        global DH_Wrapper(){
            this.recordTypeIndicator='DH';
        }
    }
    
    //Body Content (Document Line)
    global class DL_Wrapper {
        global String recordTypeIndicator {get; set;}//Fixed value == 'DL'
        global String companyCode {get; set;}
        global String whtType {get; set;}
        global String subjectToWht {get; set;}
        global String recipientType {get; set;}
        global String whtNumber {get; set;}
        global String whtCode {get; set;}
        global String exemptionNumber {get; set;}
        global String exemptionRate {get; set;}
        global String exemptionBeginDate {get; set;}
        global String exemptionEndDate {get; set;}
        global String exemptionReason {get; set;}
        global String paymentTerms {get; set;}
        global String clerk {get; set;}
        global String accountMemo {get; set;}
        global String remitAdviceEmail {get; set;}
        global String whtCountry {get; set;}
        global String paymentMethod {get; set;}
        global String ediFlag {get; set;}
        global String previousAccountNumber {get; set;}

        global DL_Wrapper(){
            this.recordTypeIndicator='DL';
        }
    }
    
    /* *********************     Bank Inbound-Flat file Classes  ************************* */  

    //Header Content ( File header)
    global class BankFH_Wrapper{
        global String recordType {get; set;}//Fixed value == 'FH'
        global String feederCode {get; set;}//Fixed value == 'SF'
        global String countryCode {get; set;}//from the request
        global String copernicInterfaceNumber {get; set;}
        global String sendingDate {get; set;}

        global String countOfTotalRecords {get; set;}//SUM( BC )
        global String countOfDocuments {get; set;}//Sum(BC)
        global String totalAmountOfLines {get; set;}
        global String totalAmountOfDebit {get; set;}
        global String totalAmountOfCredit {get; set;}

        //list of document headers
        global List<BC_Wrapper> BC {get; set;}

        global BankFH_Wrapper(){
            this.recordType = 'FH';
            this.totalAmountOfLines = '0';
            this.totalAmountOfDebit = '0';
            this.totalAmountOfCredit = '0';
            DateTime d = Date.Today() ;
            this.sendingDate = d.format('YYYYMMdd');
        }
    }

    global class BC_Wrapper{
        global String vendorId {get; set;}
        global String country {get; set;}
        global String bankId {get; set;}
        global String accountNumber {get; set;}
        global String controlKey {get; set;}
        global String numberInCollection {get; set;}//Key to specify which business partner's bank the system should use if multiple connections are maintained.??
        global String bankDetails {get; set;}
        global String accountHolder {get; set;}//Titulaire de compte AccountHolder__c

        global String iban {get; set;}
        global String bankName {get; set;}
        global BC_Wrapper(){}
    }
}