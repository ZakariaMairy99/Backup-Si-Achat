/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description
 */
public with sharing class SM021_EmailSentRequest {
   
    //on a besoin de "recordId" , "typeNotification" et "CountryCode" bien remplie pour que cette methode fonctionne!
    @InvocableMethod
    public static void sendEmailRequest(List<WR003_EmailSentRequest> sendEmailRequests)
    {
        System.debug('sendEmailRequest');
        System.debug('====> '+sendEmailRequests);
        OrgWideEmailAddress owa = EM024_OrgWideEmailAddress.getRecordByDisplayName(EM024_OrgWideEmailAddress.AXA_BOITE_MAIL);   
        
        Set<String> objectNames = new Set<String>();  
        Set<String> notifTypes = new Set<String>();  
        Set<String> countryCodes = new Set<String>();  
        Set<String> templateNames = new Set<String>();  
        Map<String,String> mapFieldsByObjName = new Map<String,String>();//l'idée c'est de construire proprement notre select from different object et different fields 
        Map<String,Set<Id>> mapSetRecordIdsByObjName = new Map<String,Set<Id>>();
        Map<Id,SObject> mapRecordDataById = new Map<Id,SObject>();
        Map<String,EmailTemplate> mapEmailTempByDevName = new Map<String,EmailTemplate>();


        for(WR003_EmailSentRequest request : sendEmailRequests){
            String sObjectName = ObjectUtils.getObjectApiNameById(request.recordId);
            request.sObjectName = sObjectName ; 

            if(mapSetRecordIdsByObjName.get(sObjectName) != null){
                mapSetRecordIdsByObjName.get(sObjectName).add(request.recordId);
            }else{
                mapSetRecordIdsByObjName.put(sObjectName,new Set<Id>{request.recordId});
            }

            objectNames.add(sObjectName);
            notifTypes.add(request.typeNotification);
            countryCodes.add(request.countryCode);
        }   

        List<EmailNotificationMatrix__mdt> emailNotifMatrixList = EM025_EmailNotificationMatrixMdt.getListUsingFilters(objectNames,notifTypes,countryCodes);

        
        if(emailNotifMatrixList != null && emailNotifMatrixList.size() > 0 ){
            for(WR003_EmailSentRequest request : sendEmailRequests){
                for(EmailNotificationMatrix__mdt emailNotif : emailNotifMatrixList){
                    if(request.countryCode == emailNotif.Country__c && request.typeNotification == emailNotif.NotificationType__c &&
                        request.sObjectName == emailNotif.Object__c){
                            if(emailNotif.CcAddresses__c != null && emailNotif.CcAddresses__c != ''){
                                request.ccEmails = new Set<String> (emailNotif.CcAddresses__c.deleteWhitespace().split(','));
                            }
                            
                            if(emailNotif.BccAddresses__c != null && emailNotif.BccAddresses__c != ''){
                                request.bccEmails = new Set<String> (emailNotif.BccAddresses__c.deleteWhitespace().split(','));
                            }
                            
                            if(emailNotif.RecipientEmailsApiNameFromObj__c != null && emailNotif.RecipientEmailsApiNameFromObj__c != ''){
                                request.recipientEmailsApiNameFromObj = new Set<String> (emailNotif.RecipientEmailsApiNameFromObj__c.deleteWhitespace().split(','));

                                if( mapFieldsByObjName.get(request.sObjectName) != null ){
                                    String fields = mapFieldsByObjName.get(request.sObjectName);
                                    mapFieldsByObjName.put(request.sObjectName,fields + ',' + emailNotif.RecipientEmailsApiNameFromObj__c.deleteWhitespace());
                                }else{
                                    mapFieldsByObjName.put(request.sObjectName,emailNotif.RecipientEmailsApiNameFromObj__c.deleteWhitespace());
                                }
                            }

                            if(emailNotif.RecipientUsersApiName__c != null && emailNotif.RecipientUsersApiName__c != ''){
                                Set<String> splitedSet = new Set<String> (emailNotif.RecipientUsersApiName__c.deleteWhitespace().split(','));
                                List<String> lookupUserApiNames = new List<String>(splitedSet);
                                for(Integer i=0 ; i<lookupUserApiNames.size() ; i++){
                                    if(lookupUserApiNames[i].endsWith('__c')){
                                        lookupUserApiNames[i] = lookupUserApiNames[i].Substring(0,lookupUserApiNames[i].length()-3)+'__r.Email';
                                    }else{
                                        lookupUserApiNames[i] = lookupUserApiNames[i] +'.Email';
                                    }
                                }
                                request.recipientUsersApiName = new Set<String>(lookupUserApiNames);
                                String addedFields = String.join(lookupUserApiNames, ',');

                                if( mapFieldsByObjName.get(request.sObjectName) != null ){
                                    String fields = mapFieldsByObjName.get(request.sObjectName);
                                    mapFieldsByObjName.put(request.sObjectName,fields + ',' + addedFields );
                                }else{
                                    mapFieldsByObjName.put(request.sObjectName,addedFields);
                                }
                            }
                            
                            if(emailNotif.RecipientEmails__c != null && emailNotif.RecipientEmails__c != ''){
                                request.recipientEmails = new Set<String> (emailNotif.RecipientEmails__c.deleteWhitespace().split(','));
                            }

                            request.templateName = emailNotif.TemplateName__c;
                            templateNames.add(emailNotif.TemplateName__c);
                            break;
                    }
                }
            }

            System.debug('====== Map Fields By ObjectName ======');
            System.debug(mapFieldsByObjName);

            if(mapFieldsByObjName.size() > 0){
                for(String objApiName : mapFieldsByObjName.keySet()){
                    String fields = mapFieldsByObjName.get(objApiName);
                    if(fields != ''){
                        fields = 'OwnerId,'+fields;
                    }else{
                        fields = 'OwnerId';
                    }
                    Map<Id,SObject> mapRecordById = new Map<Id,SObject> 
                                            (ObjectUtils.getRecordById(objApiName, fields , mapSetRecordIdsByObjName.get(objApiName)));
                                        
                    if(mapRecordById != null){
                        mapRecordDataById.putAll(mapRecordById);
                    }
                }
            }

            for(EmailTemplate emailTmp : EM026_EmailTemplate.getListByDeveloperName(templateNames) ) {
                mapEmailTempByDevName.put(emailTmp.DeveloperName,emailTmp);
            }

            for(WR003_EmailSentRequest request : sendEmailRequests){
                SObject recordData = mapRecordDataById.get(request.recordId);
                System.debug('record Data Of recordId = '+request.recordId);
                System.debug(recordData);
                Set<String> adressesToSend = new Set<String>();
                if(request.recipientEmails != null && request.recipientEmails.size()>0){
                    adressesToSend.addAll(request.recipientEmails);
                }
                if(recordData != null && request.recipientUsersApiName != null){
                    for(String apiName : request.recipientUsersApiName ){
                        String relationshipApi = apiName.Substring(0,apiName.length()-6);//delete ".Email" (-6 Char)
                        adressesToSend.add((String)recordData.getSObject(relationshipApi).get('Email'));
                    }
                }
                if(recordData != null && request.recipientEmailsApiNameFromObj != null){
                    for(String apiName : request.recipientEmailsApiNameFromObj ){
                        adressesToSend.add((String)recordData.get(apiName));
                    }
                }
                
                request.adressEmailsToSend = adressesToSend ;
                if(recordData != null  && recordData.get('OwnerId') != null){
                    request.ownerUserId = (Id)recordData.get('OwnerId') ;
                }
            }

            try{
                sendMail(owa.Id ,sendEmailRequests,mapEmailTempByDevName);
            }catch(Exception e){
                //Gestion d'erreur ...
                System.debug('Une erreur s\'est produite: '
                + e.getLineNumber() + ' : ' + e.getMessage());
            }
        }
    }

    public static void sendMail( Id orgWideEmailAddressId , List<WR003_EmailSentRequest> sendEmailRequests ,Map<String,EmailTemplate> mapEmailTempByDevName ) 
    {
        System.debug('========= sendMail Function ==========');

        // Add a technical contact
        Contact con = TECH_Contact();
        
        List<Messaging.SingleEmailMessage> msgsTosend = new List<Messaging.SingleEmailMessage>();
        for(WR003_EmailSentRequest request : sendEmailRequests){    
            // Create Email and Send
            Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
            msg.setOrgWideEmailAddressId(orgWideEmailAddressId);
            /* if(request.ownerUserId != null){
                msg.setTargetObjectId(request.ownerUserId);//Required if using a template, optional otherwise.
                msg.setTreatTargetObjectAsRecipient(false);
             }else{continue;} 
             */
            msg.setTargetObjectId(con.Id);//Required if using a template, optional otherwise.
            msg.setTreatTargetObjectAsRecipient(false);

            if(request.templateName != null && mapEmailTempByDevName.get(request.templateName) != null){
                msg.setTemplateId(mapEmailTempByDevName.get(request.templateName).Id);
            }else{continue;}

            if(request.adressEmailsToSend != null && request.adressEmailsToSend.size() > 0){
                msg.setToAddresses(new List<String>(request.adressEmailsToSend));
            }else{continue;}

            if(request.ccEmails != null && request.ccEmails.size() > 0){
                msg.setCcAddresses(new List<String>(request.ccEmails));
            }

            if(request.bccEmails != null && request.bccEmails.size() > 0){
                msg.setBccAddresses(new List<String>(request.bccEmails));
            }

            /* setWhatId :If you specify a "contact" for the targetObjectId field, you can specify an optional whatId as well. 
                             This helps to further ensure that merge fields in the template contain the correct data. */
            msg.setWhatId(request.recordId);
            msg.setSaveAsActivity(true);

            msgsTosend.add(msg);
        }

        if(msgsTosend.size() > 0){
            Messaging.sendEmail(msgsTosend);
        }
    }

    public static Contact TECH_Contact(){
        List<Contact> conList = [SELECT id FROM Contact WHERE Name = 'Notification Contact' Limit 1];
        if(conList != null && conList.size() > 0){
            return conList.get(0);
        }else{
            Contact con = new Contact(FirstName='Notification',
                                      LastName='Contact',
                                      Title='Tech Contact Used In Notification Project ');
            insert con;
            return con;
        }
    }

    /**
     * @description 
     * @author D&A TECHNOLOGIES 
     * @param listObjs 
     **/
    public static void prepareListForNotifications(List<SObject> listObjs) {
        List<WR003_EmailSentRequest> emailRequest = new List<WR003_EmailSentRequest>();
        for (SObject obj : listObjs) {
            WR003_EmailSentRequest emailWrapper =new WR003_EmailSentRequest();
            emailWrapper.sObjectName=ObjectUtils.getObjectApiNameById((Id) obj.get('Id'));//contract__c , Reception__c
            emailWrapper.recordId =(Id) obj.get('Id');         
            emailWrapper.countryCode =(String) obj.get('Country__c');
            if(emailWrapper.sObjectName == 'Contract__c'){
                if ((String) obj.get('ContractExpiredNotification__c')!=null) {
                    emailWrapper.typeNotification =(String) obj.get('ContractExpiredNotification__c'); 
                    emailRequest.add(emailWrapper);
                }
                if ((String) obj.get('BudgetLimitAlertNotification__c')!=null) {
                    emailWrapper.typeNotification =(String) obj.get('BudgetLimitAlertNotification__c'); 
                    emailRequest.add(emailWrapper);
                }
            }else if(emailWrapper.sObjectName == 'Reception__c'){
                if ((String) obj.get('TECH_ExpiredReception__c')!=null) {
                    emailWrapper.typeNotification =(String) obj.get('TECH_ExpiredReception__c'); 
                    emailRequest.add(emailWrapper);
                }
            }

        }
        for (WR003_EmailSentRequest emailR : emailRequest) {
            System.debug(emailR);
        }
        sendEmailRequest(emailRequest);
    }
}