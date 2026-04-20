@RestResource(urlMapping='/externalapproval/*')
global class ExternalApprovalEndpoint {
    @HttpGet
    global static String handleApprovalResponse() {
        try {
            String token = RestContext.request.params.get('token');
            String action = RestContext.request.params.get('action');
            
            if (String.isBlank(token) || String.isBlank(action) || 
                (!action.equalsIgnoreCase('approve') && !action.equalsIgnoreCase('reject'))) {
                return 'Invalid parameters. Action must be either "approve" or "reject".';
            }
            
            ExternalApprovalRequest__c request = [
                SELECT Id, Fournisseur__c, Status__c, ExpirationDate__c 
                FROM ExternalApprovalRequest__c 
                WHERE ApprovalToken__c = :token 
                AND Status__c = :ExternalApprovalConstants.STATUS_PENDING
                LIMIT 1
            ];
            
            if (request == null) {
                return 'Invalid or expired approval token.';
            }
            
            // Check if the request has expired
            if (request.ExpirationDate__c < DateTime.now()) {
                request.Status__c = ExternalApprovalConstants.STATUS_EXPIRED;
                update request;
                return 'This approval request has expired.';
            }
            
            // Use savepoint for transaction control
            Savepoint sp = Database.setSavepoint();
            try {
                request.Status__c = action.equalsIgnoreCase('approve') ? 
                    ExternalApprovalConstants.STATUS_APPROVED : 
                    ExternalApprovalConstants.STATUS_REJECTED;
                update request;
                
                // Update the supplier record
                Account supplier = [
                    SELECT Id, Statustest__c 
                    FROM Account 
                    WHERE Id = :request.Fournisseur__c 
                    LIMIT 1
                ];
                
                supplier.Statustest__c = request.Status__c;
                update supplier;
                
                return 'Thank you for your response. The supplier has been ' + request.Status__c.toLowerCase() + '.';
                
            } catch (Exception e) {
                Database.rollback(sp);
                throw e;
            }
        } catch (Exception e) {
            return 'Error processing your request: ' + e.getMessage();
        }
    }
}