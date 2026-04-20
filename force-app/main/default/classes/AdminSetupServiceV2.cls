public with sharing class AdminSetupServiceV2 implements Metadata.DeployCallback {
    
    @AuraEnabled
    public static String deployMetadataConfig(String developerName, String label, Map<String, Object> fieldValues) {
        if (String.isBlank(developerName) || String.isBlank(label)) {
            throw new AuraHandledException('developerName and label are required.');
        }

        Metadata.CustomMetadata customMetadata = new Metadata.CustomMetadata();
        customMetadata.fullName = 'Approval_Object_Config__mdt.' + developerName.trim();
        customMetadata.label = label.trim();
        customMetadata.values = new List<Metadata.CustomMetadataValue>();
        
        if (fieldValues != null) {
            for (String key : fieldValues.keySet()) {
                if (String.isBlank(key)) {
                    continue;
                }
                Metadata.CustomMetadataValue customField = new Metadata.CustomMetadataValue();
                customField.field = key;
                customField.value = fieldValues.get(key);
                customMetadata.values.add(customField);
            }
        }
        
        Metadata.DeployContainer mdContainer = new Metadata.DeployContainer();
        mdContainer.addMetadata(customMetadata);
        
        AdminSetupServiceV2 callback = new AdminSetupServiceV2();
        Id jobId = Metadata.Operations.enqueueDeployment(mdContainer, callback);
        return jobId;
    }
    
    // Callback handles asynchronous success/failure
    public void handleResult(Metadata.DeployResult result, Metadata.DeployCallbackContext context) {
        if (result.status == Metadata.DeployStatus.Succeeded) {
            System.debug('✅ V2 Metadata Deployment Success');
        } else {
            System.debug('❌ V2 Metadata Deployment Failed: ' + result.errorMessage);
        }
    }
}