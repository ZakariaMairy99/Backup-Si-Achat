@RestResource(urlMapping='/createAccount/*')
global with sharing class SimpleAccountREST {
    
    @HttpPost
    global static ResponseWrapper createAccount() {
        ResponseWrapper response = new ResponseWrapper();
        
        try {
            RestRequest req = RestContext.request;
            RestResponse res = RestContext.response;
            
            // Parse JSON body
            String requestBody = req.requestBody.toString();
            RequestData data = (RequestData) JSON.deserialize(requestBody, RequestData.class);
            
            // Create Account with simple fields
            Account acc = new Account();
            acc.Name = data.accountName;
            acc.Phone = data.phone;
            insert acc;
            
            response.success = true;
            response.message = 'Account créé avec succès';
            response.accountId = acc.Id;
            
            res.statusCode = 200;
            
        } catch (Exception e) {
            response.success = false;
            response.message = 'Erreur: ' + e.getMessage();
            RestContext.response.statusCode = 500;
        }
        
        return response;
    }
    
    // Request structure - only 2 fields
    global class RequestData {
        public String accountName;
        public String phone;
    }
    
    // Response structure
    global class ResponseWrapper {
        public Boolean success;
        public String message;
        public String accountId;
    }
}