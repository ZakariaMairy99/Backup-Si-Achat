/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class Lwc014_AjouterFournisseurController {
    @AuraEnabled
    public static Responsewrapper ajouerUnfournisseurEnAttente(FournisseurEnAttenteWrapper fournisseurEnAttente , List<FileWrapper> filesData){
        System.debug('fournisseurEnAttente : ' + fournisseurEnAttente);
        Responsewrapper response = new Responsewrapper();
        //System.debug('listDocumentsId : ' + listDocumentsId);
        try {
            Account fournisseur = insertFournisseur(fournisseurEnAttente);
            insertContentDocumentLinks(fournisseur , filesData);
            response.IsSuccess=true;
            response.msg=fournisseur.Id;
            return response;
            
        } catch (Exception e ) {
            
            response.IsFailed=true;
            response.msg=e.getMessage();
            return response;
        }
        

    }

    public static Account insertFournisseur(FournisseurEnAttenteWrapper fournisseurEnAttente){

        Account fournisseur = new Account();
        fournisseur.BillingCity = fournisseurEnAttente.adresse.city;
        fournisseur.BillingPostalCode = fournisseurEnAttente.adresse.postalcode;
        fournisseur.BillingStreet = fournisseurEnAttente.adresse.street;
        fournisseur.EmailPrincipale__c = fournisseurEnAttente.email;
        fournisseur.Name = fournisseurEnAttente.nomFournisseur;
        fournisseur.RecordTypeId = '012WS000000MHF7YAO';
        fournisseur.Status__c = 'En cours de validation';

        insert fournisseur;

        return fournisseur;
    }

    public static void insertContentDocumentLinks(Account fournisseur , List<FileWrapper> filesData){
        // List to store all ContentVersion objects for insertion
    List<ContentVersion> contentVersions = new List<ContentVersion>();

    // Iterate through the list of files
    for (FileWrapper file :  filesData) {
        // Decode the base64 data
        String base64Data = EncodingUtil.urlDecode(file.base64Data, 'UTF-8');

        // Create and configure ContentVersion
        ContentVersion contentVersion = new ContentVersion();
        contentVersion.ContentLocation = 'S'; // Document is in Salesforce
        contentVersion.PathOnClient = file.fileName; // File name with extension
        contentVersion.Origin = 'C'; // Content Origin
        contentVersion.OwnerId = UserInfo.getUserId(); // Owner of the file
        contentVersion.Title = file.fileName; // Name of the file
        contentVersion.VersionData = EncodingUtil.base64Decode(base64Data); // File content

        // Add the ContentVersion to the list
        contentVersions.add(contentVersion);
    }

    // Insert all ContentVersion records at once
    insert contentVersions;

    // List to store ContentDocumentLink objects for insertion
    List<ContentDocumentLink> contentDocumentLinks = new List<ContentDocumentLink>();

    // Fetch the ContentDocumentIds for the inserted ContentVersions and link them
    for (ContentVersion contentVersion : contentVersions) {
        Id contentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =: contentVersion.Id].ContentDocumentId;

        // Create and configure ContentDocumentLink
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink();
        contentDocumentLink.ContentDocumentId = contentDocumentId; // Add ContentDocumentId
        contentDocumentLink.LinkedEntityId = fournisseur.Id; // Add attachment parentId
        contentDocumentLink.ShareType = 'I'; // Permission level
        contentDocumentLink.Visibility = 'AllUsers'; // Visibility setting

        // Add the ContentDocumentLink to the list
        contentDocumentLinks.add(contentDocumentLink);
    }

    // Insert all ContentDocumentLink records at once
    insert contentDocumentLinks;
    }

    public class FileWrapper{
        @AuraEnabled
        public String fileName {get;set;}  
        @AuraEnabled
        public String base64Data {get;set;}
        public FileWrapper(){
        }

        public FileWrapper(String fileName, String base64Data){
            this.fileName = fileName;
            this.base64Data = base64Data;
          
        }
    }
    public class Responsewrapper{
        @AuraEnabled
        public Boolean IsSuccess {get;set;}  
        @AuraEnabled
        public Boolean IsFailed {get;set;}
        @AuraEnabled
        public String msg {get;set;}  
        public Responsewrapper(){
        }

        public Responsewrapper(Boolean IsSuccess, Boolean IsFailed, String msg){
            this.IsSuccess = IsSuccess;
            this.IsFailed =  IsFailed;
            this.msg = msg;
          
        }
    }

    public class FournisseurEnAttenteWrapper {
        @AuraEnabled
        public String civilite {get;set;}  
        @AuraEnabled
        public String nomFournisseur {get;set;}
        @AuraEnabled
        public String email {get;set;} 
        @AuraEnabled
        public String phone {get;set;}    
        @AuraEnabled
        public AdresseWrapper adresse {get;set;}

        public FournisseurEnAttenteWrapper(){
            adresse = new AdresseWrapper();
        }

        public FournisseurEnAttenteWrapper(String civilite, String nomFournisseur, String email, String phone, AdresseWrapper adresse){
            this.civilite = civilite;
            this.nomFournisseur = nomFournisseur;
            this.email = email;
            this.phone = phone;
            this.adresse = adresse;
        }

    }

    
    public class AdresseWrapper{
        @AuraEnabled
        public String street {get;set;}
        @AuraEnabled
        public String city {get;set;}
        @AuraEnabled
        public String country {get;set;}
        @AuraEnabled
        public String postalcode {get;set;}

        public AdresseWrapper(){
        }

        public AdresseWrapper(String street, String city, String country, String postalcode){
            this.street = street;
            this.city = city;
            this.country = country;
            this.postalcode = postalcode;
        }
    }
}