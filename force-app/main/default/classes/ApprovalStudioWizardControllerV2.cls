/**
 * @description Controller for Approval Studio Wizard V2.
 */
public with sharing class ApprovalStudioWizardControllerV2 implements Metadata.DeployCallback {
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAvailableObjects() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        Map<String, Schema.SObjectType> describeMap = Schema.getGlobalDescribe();
        Set<String> standardIncluded = new Set<String>{ 'Account', 'Contract' };

        for (String apiName : describeMap.keySet()) {
            Schema.DescribeSObjectResult d = describeMap.get(apiName).getDescribe();
            if (!d.isQueryable()) {
                continue;
            }
            if (!(apiName.endsWith('__c') || standardIncluded.contains(apiName))) {
                continue;
            }
            options.add(new Map<String, String>{
                'label' => d.getLabel() + ' (' + apiName + ')',
                'value' => apiName
            });
        }

        return sortOptions(options);
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getObjectFields(String objectApiName) {
        if (String.isBlank(objectApiName)) {
            throw new AuraHandledException('objectApiName is required.');
        }
        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectApiName);
        if (objectType == null) {
            throw new AuraHandledException('Unknown object: ' + objectApiName);
        }

        List<Map<String, String>> options = new List<Map<String, String>>();
        Map<String, Schema.SObjectField> fieldMap = objectType.getDescribe().fields.getMap();
        for (String fieldApi : fieldMap.keySet()) {
            Schema.DescribeFieldResult f = fieldMap.get(fieldApi).getDescribe();
            options.add(new Map<String, String>{
                'label' => f.getLabel() + ' (' + fieldApi + ')',
                'value' => fieldApi
            });
        }
        return sortOptions(options);
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getRecordTypes(String objectApiName) {
        if (String.isBlank(objectApiName)) {
            throw new AuraHandledException('objectApiName is required.');
        }
        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectApiName);
        if (objectType == null) {
            throw new AuraHandledException('Unknown object: ' + objectApiName);
        }

        List<Map<String, String>> options = new List<Map<String, String>>();
        for (Schema.RecordTypeInfo rt : objectType.getDescribe().getRecordTypeInfos()) {
            if (rt.isAvailable() && !rt.isMaster()) {
                options.add(new Map<String, String>{
                    'label' => rt.getName(),
                    'value' => rt.getDeveloperName()
                });
            }
        }
        return sortOptions(options);
    }

    @AuraEnabled
    public static String saveWizardConfiguration(Map<String, Object> configData, List<ApprovalMatrixParameter__c> matrixRules) {
        if (configData == null) {
            throw new AuraHandledException('configData is required.');
        }

        String objectApiName = (String) configData.get('objectApiName');
        if (String.isBlank(objectApiName)) {
            throw new AuraHandledException('Object API Name is required.');
        }

        String country = (String) configData.get('country');
        if (String.isBlank(country)) {
            country = 'MA';
        }

        String recordTypeName = (String) configData.get('recordTypeName');
        if (recordTypeName == null) {
            recordTypeName = '';
        }

        if (matrixRules == null) {
            matrixRules = new List<ApprovalMatrixParameter__c>();
        }

        for (ApprovalMatrixParameter__c rule : matrixRules) {
            if (String.isBlank(rule.Object__c)) {
                rule.Object__c = objectApiName;
            }
            if (String.isBlank(rule.Country__c)) {
                rule.Country__c = country;
            }
            if (String.isBlank(rule.RecordTypeDevelopperName__c)) {
                rule.RecordTypeDevelopperName__c = recordTypeName;
            }
        }

        if (!matrixRules.isEmpty()) {
            upsert matrixRules;
        }

        Metadata.DeployContainer mdContainer = new Metadata.DeployContainer();

        // 1) Approval_Object_Config__mdt
        String configDevName = sanitizeDeveloperName(
            (String) configData.get('configDeveloperName'),
            objectApiName + '_Config'
        );
        Metadata.CustomMetadata objectConfig = new Metadata.CustomMetadata();
        objectConfig.fullName = 'Approval_Object_Config__mdt.' + configDevName;
        objectConfig.label = (String) (configData.get('configLabel') == null ? configDevName : configData.get('configLabel'));
        objectConfig.values = new List<Metadata.CustomMetadataValue>();
        addCustomMetadataValue(objectConfig, 'SObject_API_Name__c', objectApiName);
        addCustomMetadataValue(objectConfig, 'Amount_Field_API_Name__c', (String) configData.get('amountFieldApiName'));
        addCustomMetadataValue(objectConfig, 'Country_Field_API_Name__c', (String) configData.get('countryFieldApiName'));
        addCustomMetadataValue(objectConfig, 'Cost_Center_Field_API_Name__c', (String) configData.get('costCenterFieldApiName'));
        addCustomMetadataValue(objectConfig, 'RecordType_DevName_Field__c', (String) configData.get('recordTypeFieldPath'));
        addCustomMetadataValue(objectConfig, 'Bypass_Record_Types__c', (String) configData.get('bypassRecordTypes'));
        addCustomMetadataValue(objectConfig, 'Child_Line_Object_API__c', (String) configData.get('childLineObjectApi'));
        addCustomMetadataValue(objectConfig, 'Child_Lookup_To_Parent__c', (String) configData.get('childLookupToParent'));
        addCustomMetadataValue(objectConfig, 'Child_Cost_Center_Field__c', (String) configData.get('childCostCenterField'));
        addCustomMetadataValue(objectConfig, 'Child_Family_Code_Field__c', (String) configData.get('childFamilyCodeField'));
        if (configData.containsKey('hasChildLines')) {
            addCustomMetadataValue(objectConfig, 'Has_Child_Lines__c', configData.get('hasChildLines'));
        }
        if (configData.containsKey('evaluatorClass')) {
            addCustomMetadataValue(objectConfig, 'Evaluator_Class__c', configData.get('evaluatorClass'));
        }
        mdContainer.addMetadata(objectConfig);

        // 2) Approval_Matrix_Order__mdt
        List<Object> sequenceRows = (List<Object>) configData.get('sequenceRows');
        if (sequenceRows != null) {
            for (Object rowObj : sequenceRows) {
                Map<String, Object> row = (Map<String, Object>) rowObj;
                String roleName = (String) row.get('roleName');
                if (String.isBlank(roleName)) {
                    continue;
                }
                Decimal orderValue = parseDecimal(row.get('order'));
                if (orderValue == null) {
                    continue;
                }

                String orderDevName = sanitizeDeveloperName(
                    null,
                    objectApiName + '_' + roleName + '_' + String.valueOf(orderValue)
                );
                Metadata.CustomMetadata orderConfig = new Metadata.CustomMetadata();
                orderConfig.fullName = 'Approval_Matrix_Order__mdt.' + orderDevName;
                orderConfig.label = roleName;
                orderConfig.values = new List<Metadata.CustomMetadataValue>();
                addCustomMetadataValue(orderConfig, 'Object__c', objectApiName);
                addCustomMetadataValue(orderConfig, 'Country__c', country);
                addCustomMetadataValue(orderConfig, 'RecordTypeName__c', recordTypeName);
                addCustomMetadataValue(orderConfig, 'Order__c', orderValue);
                mdContainer.addMetadata(orderConfig);
            }
        }

        ApprovalStudioWizardControllerV2 callback = new ApprovalStudioWizardControllerV2();
        Id jobId = Metadata.Operations.enqueueDeployment(mdContainer, callback);
        return String.valueOf(jobId);
    }

    public void handleResult(Metadata.DeployResult result, Metadata.DeployCallbackContext context) {
        if (result.status == Metadata.DeployStatus.Succeeded) {
            System.debug('ApprovalStudioWizardControllerV2 metadata deployment succeeded.');
        } else {
            System.debug('ApprovalStudioWizardControllerV2 metadata deployment failed: ' + result.errorMessage);
        }
    }

    private static void addCustomMetadataValue(Metadata.CustomMetadata customMetadata, String fieldApiName, Object value) {
        if (String.isBlank(fieldApiName) || value == null || String.valueOf(value).trim() == '') {
            return;
        }
        Metadata.CustomMetadataValue v = new Metadata.CustomMetadataValue();
        v.field = fieldApiName;
        v.value = value;
        customMetadata.values.add(v);
    }

    private static String sanitizeDeveloperName(String preferredValue, String fallbackValue) {
        String source = String.isNotBlank(preferredValue) ? preferredValue : fallbackValue;
        if (String.isBlank(source)) {
            source = 'Wizard_Config';
        }
        String clean = source.replaceAll('[^A-Za-z0-9_]', '_');
        while (clean.contains('__')) {
            clean = clean.replace('__', '_');
        }
        if (!Pattern.matches('^[A-Za-z].*', clean)) {
            clean = 'A_' + clean;
        }
        if (clean.length() > 40) {
            clean = clean.substring(0, 40);
        }
        return clean;
    }

    private static Decimal parseDecimal(Object value) {
        if (value == null) {
            return null;
        }
        try {
            return Decimal.valueOf(String.valueOf(value));
        } catch (Exception e) {
            return null;
        }
    }

    private static List<Map<String, String>> sortOptions(List<Map<String, String>> options) {
        if (options == null) {
            return new List<Map<String, String>>();
        }
        for (Integer i = 0; i < options.size(); i++) {
            Integer minIndex = i;
            for (Integer j = i + 1; j < options.size(); j++) {
                String left = options[minIndex] == null ? '' : options[minIndex].get('label');
                String right = options[j] == null ? '' : options[j].get('label');
                if (right != null && (left == null || right.toLowerCase() < left.toLowerCase())) {
                    minIndex = j;
                }
            }
            if (minIndex != i) {
                Map<String, String> temp = options[i];
                options[i] = options[minIndex];
                options[minIndex] = temp;
            }
        }
        return options;
    }
}