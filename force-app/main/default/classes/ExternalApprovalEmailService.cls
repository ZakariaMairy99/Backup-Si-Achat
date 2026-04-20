global class ExternalApprovalEmailService implements Messaging.InboundEmailHandler {
    global Messaging.InboundEmailResult handleInboundEmail(Messaging.InboundEmail email, Messaging.InboundEnvelope envelope) {
        Messaging.InboundEmailResult result = new Messaging.InboundEmailResult();
        
        try {
            // Extract token from subject line
            String token = '';
            Pattern p = Pattern.compile('\\[TOKEN:(.*?)\\]');
            Matcher m = p.matcher(email.subject);
            if (m.find()) {
                token = m.group(1);
            } else {
                sendResponseEmail(envelope.fromAddress, 'Invalid Token', 'No valid token found in email subject.');
                return result;
            }
            
            // Find the pending approval request
            ExternalApprovalRequest__c request = [
                SELECT Id, Fournisseur__c, Status__c, ExpirationDate__c, Email__c 
                FROM ExternalApprovalRequest__c 
                WHERE ApprovalToken__c = :token 
                AND Status__c = :ExternalApprovalConstants.STATUS_PENDING
                AND Email__c = :envelope.fromAddress
                LIMIT 1
            ];
            
            // Validate expiration
            if (request.ExpirationDate__c < DateTime.now()) {
                request.Status__c = ExternalApprovalConstants.STATUS_EXPIRED;
                update request;
                sendResponseEmail(envelope.fromAddress, 'Expired', 'This approval request has expired.');
                return result;
            }
            
            // Parse response, considering only the first few lines (ignoring quoted email content)
            String emailBody = email.plainTextBody.trim().toUpperCase();
            String[] lines = emailBody.split('\n');
            String action = '';

            // Only check the first line for the response (ignoring any quoted content)
            if (lines.size() > 0) {  // Use .size() instead of .length
                String responseLine = lines[0].trim();
                
                // Prioritize rejection
                if (responseLine.contains('REJECT')) {
                    action = ExternalApprovalConstants.STATUS_REJECTED;
                } else if (responseLine.contains('APPROVE')) {
                    action = ExternalApprovalConstants.STATUS_APPROVED;
                } else {
                    sendResponseEmail(envelope.fromAddress, 'Invalid Response', 
                        'Please reply with either APPROVE or REJECT in your message.');
                    return result;
                }
            } else {
                sendResponseEmail(envelope.fromAddress, 'Invalid Response', 
                    'No valid response found in your email. Please reply with either APPROVE or REJECT.');
                return result;
            }
            
            // Use savepoint for transaction control
            Savepoint sp = Database.setSavepoint();
            try {
                // Update approval request
                request.Status__c = action;
                update request;
                
                // Update supplier record
                Account supplier = [
                    SELECT Id, Statustest__c 
                    FROM Account 
                    WHERE Id = :request.Fournisseur__c 
                    LIMIT 1
                ];
                
                supplier.Statustest__c = action;
                update supplier;

                // update ExternalApprovalRequest__c record
                ExternalApprovalRequest__c externalApprovalRequest = [
                    SELECT Id, Status__c
                    FROM ExternalApprovalRequest__c
                    WHERE Id = :request.Id
                ];
                externalApprovalRequest.Status__c = action;
                update externalApprovalRequest;
                

                
                // Send confirmation
                sendResponseEmail(envelope.fromAddress, 'Response Processed', 
                    'Your response has been processed. The supplier has been ' + action.toLowerCase() + '.');
                
            } catch (Exception e) {
                Database.rollback(sp);
                throw e;
            }
            
        } catch (Exception e) {
            sendResponseEmail(envelope.fromAddress, 'Error', 
                'Error processing your response: ' + e.getMessage());
        }
        
        result.success = true;
        return result;
    }
    
    private void sendResponseEmail(String toAddress, String subject, String body) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new String[] { toAddress });
        email.setSubject('Approval Response: ' + subject);
        email.setPlainTextBody(body);
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email });
    }
}