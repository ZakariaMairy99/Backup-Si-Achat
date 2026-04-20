/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description
 */
public with sharing class WR003_EmailSentRequest {
    
    
    @InvocableVariable(label='Record Id' description='recordId' required=true)
    public Id recordId ;
    
    @InvocableVariable(label='Type notification' description='typeNotification' required=true)
    public String typeNotification ;
    
    @InvocableVariable(label='Country code' description='countryCode' required=true)
    public String countryCode ;
    
    public String sObjectName {get; set;}
    public Id ownerUserId {get; set;}
    public String templateName {get; set;}
    public Set<String> ccEmails {get; set;}
    public Set<String> bccEmails {get; set;}
    
    
    public Set<String> adressEmailsToSend {get; set;}
    public Set<String> recipientEmails {get; set;}
    public Set<String> recipientUsersApiName {get; set;}
    public Set<String> recipientEmailsApiNameFromObj {get; set;}
    
}