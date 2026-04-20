public with sharing class ExternalApprovalController {
    @AuraEnabled
    public static Map<String, Object> getRecordDetails(Id recordId, List<String> selectedFields, List<String> selectedRelatedLists) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            // Get the object type from the record ID
            String objectType = recordId.getSObjectType().getDescribe().getName();
            
            // Build dynamic SOQL for main record
            String query = 'SELECT ' + String.join(selectedFields, ',') + 
                         ' FROM ' + objectType + 
                         ' WHERE Id = :recordId';
            
            SObject record = Database.query(query);
            result.put('mainRecord', record);
            
            // Get related lists if any are selected
            Map<String, List<SObject>> relatedRecords = new Map<String, List<SObject>>();
            for (String relatedList : selectedRelatedLists) {
                String relationshipField = getRelationshipField(objectType, relatedList);
                if (String.isNotBlank(relationshipField)) {
                    // Get all fields for the related object
                    List<String> relatedFields = getAllFieldsForObject(relatedList);
                    String relatedQuery = 'SELECT ' + String.join(relatedFields, ',') + 
                                        ' FROM ' + relatedList + 
                                        ' WHERE ' + relationshipField + ' = :recordId';
                    relatedRecords.put(relatedList, Database.query(relatedQuery));
                }
            }
            result.put('relatedRecords', relatedRecords);
            
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error getting record details: ' + e.getMessage());
        }
    }

    private static List<String> getAllFieldsForObject(String objectName) {
        List<String> fields = new List<String>();
        Schema.DescribeSObjectResult describeResult = Schema.getGlobalDescribe().get(objectName).getDescribe();
        Map<String, Schema.SObjectField> fieldMap = describeResult.fields.getMap();
        
        for (String fieldName : fieldMap.keySet()) {
            Schema.DescribeFieldResult fieldDescribe = fieldMap.get(fieldName).getDescribe();
            if (fieldDescribe.isAccessible()) {
                fields.add(fieldName);
            }
        }
        return fields;
    }

    private static String getRelationshipField(String parentObject, String childObject) {
        // Get the child object's schema
        Schema.DescribeSObjectResult childSchema = Schema.getGlobalDescribe().get(childObject).getDescribe();
        Map<String, Schema.SObjectField> fieldMap = childSchema.fields.getMap();
        
        // Look through all fields to find reference fields to the parent object
        for (String fieldName : fieldMap.keySet()) {
            Schema.DescribeFieldResult fieldDescribe = fieldMap.get(fieldName).getDescribe();
            
            // Check if this is a reference field
            if (fieldDescribe.getType() == Schema.DisplayType.REFERENCE) {
                // Get the list of referenced objects
                List<Schema.SObjectType> referenceTo = fieldDescribe.getReferenceTo();
                
                // Check if this field references our parent object
                for (Schema.SObjectType reference : referenceTo) {
                    if (reference.getDescribe().getName().equalsIgnoreCase(parentObject)) {
                        return fieldName;
                    }
                }
            }
        }
        
        System.debug('No relationship field found from ' + childObject + ' to ' + parentObject);
        return null;
    }

    @AuraEnabled
    public static void sendExternalApprovalEmail(Id recordId, String approverEmail, 
                                               String supplierName, DateTime expirationDate,
                                               String recordDetails) {
        try {
            // Input validation
            if (recordId == null || String.isBlank(approverEmail) || 
                String.isBlank(supplierName) || expirationDate == null) {
                throw new AuraHandledException('Missing required fields.');
            }
            
            if (expirationDate <= DateTime.now()) {
                throw new AuraHandledException('Expiration date must be in the future.');
            }
            
            // Generate unique token
            String token = generateUniqueToken();
            
            // Create the approval request record
            ExternalApprovalRequest__c request = new ExternalApprovalRequest__c(
                Name = 'Approval Request - ' + supplierName,
                Email__c = approverEmail,
                Status__c = ExternalApprovalConstants.STATUS_PENDING,
                ApprovalToken__c = token,
                Fournisseur__c = recordId,
                ExpirationDate__c = expirationDate,
                RecordDetails__c = recordDetails
            );
            insert request;
            // in the same way create the approval history record with the same fields
            ApprovationHistory__c history = new ApprovationHistory__c(
                Status__c = ExternalApprovalConstants.STATUS_PENDING,
                Provider__c = recordId,
                Email__c = approverEmail,
                Action__c='envoie de mail pour approbation',
                ActionDate__c=Date.today(),
                ExpirationDate__c = expirationDate,
                RecordDetails__c = recordDetails,
                user__c = UserInfo.getUserId()
            );
            insert history;
            
            // Create the email message
            Messaging.SingleEmailMessage email = createEmailWithDynamicContent(
                approverEmail, supplierName, expirationDate, token, recordDetails
            );
            
            // Send the email
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email });
            
        } catch (Exception e) {
            throw new AuraHandledException('Error sending approval request: ' + e.getMessage());
        }
    }
    
    private static Messaging.SingleEmailMessage createEmailWithDynamicContent(
        String approverEmail, String supplierName, DateTime expirationDate, 
        String token, String recordDetails) {
            
        Map<String, Object> recordData = (Map<String, Object>)JSON.deserializeUntyped(recordDetails);
        
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new String[] { approverEmail });
        email.setReplyTo(ExternalApprovalConstants.EMAIL_SERVICE_ADDRESS);
        email.setSubject('Approval Request for: ' + supplierName + ' [TOKEN:' + token + ']');
        
        String htmlBody = createHTMLEmailBody(supplierName, expirationDate, approverEmail, token, recordData);
        String plainTextBody = createPlainTextBody(supplierName, expirationDate, approverEmail, recordData);
        
        email.setHtmlBody(htmlBody);
        email.setPlainTextBody(plainTextBody);
        
        return email;
    }

    private static String createHTMLEmailBody(String supplierName, DateTime expirationDate, 
                                            String approverEmail, String token,
                                            Map<String, Object> recordData) {
        String replyAddress = ExternalApprovalConstants.EMAIL_SERVICE_ADDRESS;
        String approveSubject = 'RE: Approval Request for: ' + supplierName + ' [TOKEN:' + token + ']';
        
        return '<!DOCTYPE html>' +
               '<html>' +
               '<head>' +
               '<meta charset="UTF-8">' +
               '<meta name="viewport" content="width=device-width, initial-scale=1.0">' +
               '</head>' +
               '<body style="margin: 0; padding: 0; font-family: Arial, sans-serif; line-height: 1.6;">' +
               '<div style="max-width: 600px; margin: 0 auto; padding: 20px; background-color: #ffffff;">' +
               
               '<div style="background-color: #1a73e8; color: white; padding: 20px; border-radius: 8px 8px 0 0; text-align: center;">' +
               '<h1 style="margin: 0; font-size: 24px;">Approval Request</h1>' +
               '</div>' +
               
               '<div style="padding: 20px; background-color: #f8f9fa; border: 1px solid #e9ecef;">' +
               '<p style="font-size: 16px; color: #202124;">Please review the following approval request:</p>' +
               
               createRecordDetailsHtml(recordData) +
               
               '<div style="text-align: center; margin: 30px 0;">' +
               '<a href="mailto:' + replyAddress + '?subject=' + EncodingUtil.urlEncode(approveSubject, 'UTF-8') + '&body=APPROVE" ' +
               'style="display: inline-block; background-color: #1a73e8; color: white; padding: 12px 24px; ' +
               'text-decoration: none; border-radius: 4px; margin: 0 10px; font-weight: bold;">Approve</a>' +
               
               '<a href="mailto:' + replyAddress + '?subject=' + EncodingUtil.urlEncode(approveSubject, 'UTF-8') + '&body=REJECT" ' +
               'style="display: inline-block; background-color: #dc3545; color: white; padding: 12px 24px; ' +
               'text-decoration: none; border-radius: 4px; margin: 0 10px; font-weight: bold;">Reject</a>' +
               '</div>' +
               
               '<div style="background-color: #e8f0fe; padding: 15px; border-radius: 4px; margin-top: 20px;">' +
               '<p style="margin: 0; color: #1a73e8; font-weight: bold;">Important Notes:</p>' +
               '<ul style="margin: 10px 0; padding-left: 20px; color: #202124;">' +
               '<li>Your response must come from: ' + approverEmail + '</li>' +
               '<li>This request will expire on: ' + expirationDate.format() + '</li>' +
               '<li>You can also reply to this email with APPROVE or REJECT in your response</li>' +
               '</ul>' +
               '</div>' +
               '</div>' +
               
               '<div style="background-color: #f8f9fa; padding: 20px; border-radius: 0 0 8px 8px; ' +
               'text-align: center; font-size: 12px; color: #5f6368; border: 1px solid #e9ecef; border-top: none;">' +
               '<p style="margin: 0;">This is an automated message. Please do not reply to this email address.</p>' +
               '</div>' +
               
               '</div>' +
               '</body>' +
               '</html>';
    }

    private static String createRecordDetailsHtml(Map<String, Object> recordData) {
        String html = '<div style="margin: 20px 0; padding: 15px; background-color: white; border-radius: 4px;">';
        
        // Main record details
        Map<String, Object> mainRecord = (Map<String, Object>)recordData.get('mainRecord');
        html += '<h3 style="margin: 0 0 10px 0; color: #202124;">Record Details</h3>';
        html += createFieldTable(mainRecord);
        
        // Related records
        Map<String, Object> relatedRecords = (Map<String, Object>)recordData.get('relatedRecords');
        if (relatedRecords != null && !relatedRecords.isEmpty()) {
            html += '<h3 style="margin: 20px 0 10px 0; color: #202124;">Related Records</h3>';
            for (String relatedList : relatedRecords.keySet()) {
                html += '<h4 style="margin: 10px 0; color: #1a73e8;">' + relatedList + '</h4>';
                List<Object> records = (List<Object>)relatedRecords.get(relatedList);
                if (!records.isEmpty()) {
                    // Create table for each related record
                    html += '<div style="overflow-x: auto;">';
                    html += '<table style="width: 100%; border-collapse: collapse; margin: 10px 0;">';
                    
                    // Table headers - filter out Id and reference fields
                    Map<String, Object> firstRecord = (Map<String, Object>)records[0];
                    List<String> validFields = getValidFields(firstRecord);
                    
                    html += '<tr style="background-color: #f8f9fa;">';
                    for (String field : validFields) {
                        html += '<th style="padding: 8px; border: 1px solid #dee2e6; text-align: left;">' + 
                               field + '</th>';
                    }
                    html += '</tr>';
                    
                    // Table rows
                    for (Object record : records) {
                        Map<String, Object> recordMap = (Map<String, Object>)record;
                        html += '<tr>';
                        for (String field : validFields) {
                            html += '<td style="padding: 8px; border: 1px solid #dee2e6;">' + 
                                   String.valueOf(recordMap.get(field)) + '</td>';
                        }
                        html += '</tr>';
                    }
                    html += '</table>';
                    html += '</div>';
                } else {
                    html += '<p style="margin: 5px 0; color: #5f6368;">No records found</p>';
                }
            }
        }
        
        html += '</div>';
        return html;
    }

    private static List<String> getValidFields(Map<String, Object> record) {
        List<String> validFields = new List<String>();
        for (String field : record.keySet()) {
            // Skip Id fields and reference fields (ending with '__c' and containing 'Id')
            if (!field.equalsIgnoreCase('Id') && 
                !field.endsWith('Id') && 
                !(field.endsWith('__c') && record.get(field) instanceof Id)) {
                validFields.add(field);
            }
        }
        return validFields;
    }

    private static String createFieldTable(Map<String, Object> record) {
        String html = '<div style="overflow-x: auto;">';
        html += '<table style="width: 100%; border-collapse: collapse; margin: 10px 0;">';
        
        for (String field : record.keySet()) {
            if (field != 'Id') {
                html += '<tr>' +
                        '<td style="padding: 8px; border: 1px solid #dee2e6; background-color: #f8f9fa; font-weight: bold; width: 30%;">' + 
                        field + '</td>' +
                        '<td style="padding: 8px; border: 1px solid #dee2e6;">' + 
                        String.valueOf(record.get(field)) + '</td>' +
                        '</tr>';
            }
        }
        
        html += '</table>';
        html += '</div>';
        return html;
    }

    private static String createPlainTextBody(String supplierName, DateTime expirationDate, 
                                            String approverEmail, Map<String, Object> recordData) {
        String body = 'Please review the following approval request:\n\n';
        
        // Add record details
        Map<String, Object> mainRecord = (Map<String, Object>)recordData.get('mainRecord');
        body += '=== Record Details ===\n';
        for (String field : mainRecord.keySet()) {
            if (!field.equalsIgnoreCase('Id')) {
                body += field + ': ' + String.valueOf(mainRecord.get(field)) + '\n';
            }
        }
        
        // Add related records
        Map<String, Object> relatedRecords = (Map<String, Object>)recordData.get('relatedRecords');
        if (relatedRecords != null && !relatedRecords.isEmpty()) {
            body += '\n=== Related Records ===\n';
            for (String relatedList : relatedRecords.keySet()) {
                body += '\n' + relatedList + ':\n';
                List<Object> records = (List<Object>)relatedRecords.get(relatedList);
                if (!records.isEmpty()) {
                    // Get all fields from first record
                    Map<String, Object> firstRecord = (Map<String, Object>)records[0];
                    List<String> allFields = new List<String>(firstRecord.keySet());
                    
                    // Add headers
                    for (String field : allFields) {
                        body += field + '\t';
                    }
                    body += '\n' + '-'.repeat(50) + '\n';
                    
                    // Add record details
                    for (Object record : records) {
                        Map<String, Object> recordMap = (Map<String, Object>)record;
                        for (String field : allFields) {
                            // check for the lookup fields assuming they all contain Id in the apiName
                            if (field.contains('Id') && field != 'Id') {
                                try {
                                    // Get the Id value
                                    String idValue = String.valueOf(recordMap.get(field));
                                    
                                    if (String.isNotBlank(idValue) && idValue instanceOf Id) {
                                        // Get the object type from the Id
                                        Id recordId = (Id)idValue;
                                        String objectType = recordId.getSObjectType().getDescribe().getName();
                                        
                                        // Query the referenced record's Name field
                                        String query = 'SELECT Name FROM ' + objectType + ' WHERE Id = :recordId LIMIT 1';
                                        SObject referencedRecord = Database.query(query);
                                        
                                        // Add the name instead of the Id
                                        if (referencedRecord != null) {
                                            body += String.valueOf(referencedRecord.get('Name')) + '\t';
                                            continue;
                                        }
                                    }
                                } catch (Exception e) {
                                    // If any error occurs, fallback to the Id value
                                    System.debug('Error getting referenced record name: ' + e.getMessage());
                                }
                            }
                            // If not a lookup field or if lookup processing failed, add the original value
                            body += String.valueOf(recordMap.get(field)) + '\t';
                        }
                        body += '\n';
                    }
                } else {
                    body += 'No records found\n';
                }
                body += '\n';
            }
        }
        
        body += '\nTo respond to this approval request:\n' +
                '1. Simply REPLY to this email with one of these words:\n' +
                '   - Type APPROVE to approve the request\n' +
                '   - Type REJECT to reject the request\n\n' +
                'Important Notes:\n' +
                '- Your response must come from this email address: ' + approverEmail + '\n' +
                '- This request will expire on: ' + expirationDate.format() + '\n' +
                '- Please only include APPROVE or REJECT in your response\n';
        
        return body;
    }
    
    private static String generateUniqueToken() {
        Integer attempts = 0;
        Integer maxAttempts = ExternalApprovalConstants.TOKEN_RETRY_LIMIT;
        
        while (attempts < maxAttempts) {
            // Generate a random token
            Blob cryptoKey = Crypto.generateAesKey(128);
            String token = EncodingUtil.base64Encode(cryptoKey);
            
            // Remove special characters and truncate to ensure consistent format
            token = token.replaceAll('[^a-zA-Z0-9]', '');
            if (token.length() > 32) {
                token = token.substring(0, 32);
            }
            
            // Check if token already exists
            List<ExternalApprovalRequest__c> existing = [
                SELECT Id 
                FROM ExternalApprovalRequest__c 
                WHERE ApprovalToken__c = :token 
                LIMIT 1
            ];
            
            if (existing.isEmpty()) {
                return token;
            }
            
            attempts++;
        }
        
        throw new AuraHandledException('Unable to generate unique token after ' + 
                                     maxAttempts + ' attempts. Please try again.');
    }
}