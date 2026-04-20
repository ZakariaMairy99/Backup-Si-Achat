public with sharing class DynamicRelatedListController {

    public class DropdownOption implements Comparable {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String value { get; set; }
        @AuraEnabled public Boolean isReference { get; set; }

        public DropdownOption(String label, String value) {
            this.label = label;
            this.value = value;
            this.isReference = false;
        }

        public DropdownOption(String label, String value, Boolean isReference) {
            this.label = label;
            this.value = value;
            this.isReference = isReference;
        }

        public Integer compareTo(Object other) {
            DropdownOption option = (DropdownOption)other;

            String thisLabel = label == null ? '' : label.toLowerCase();
            String otherLabel = (option == null || option.label == null) ? '' : option.label.toLowerCase();
            Integer labelCompare = thisLabel.compareTo(otherLabel);
            if (labelCompare != 0) {
                return labelCompare;
            }

            String thisValue = value == null ? '' : value.toLowerCase();
            String otherValue = (option == null || option.value == null) ? '' : option.value.toLowerCase();
            return thisValue.compareTo(otherValue);
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<DropdownOption> getObjectFieldOptions(String sObjectName) {
        if (String.isBlank(sObjectName)) {
            return new List<DropdownOption>();
        }

        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey(sObjectName)) {
            throw new AuraHandledException('Objet invalide : ' + sObjectName);
        }

        Schema.DescribeSObjectResult objectDescribe = globalDescribe.get(sObjectName).getDescribe();
        if (!objectDescribe.isAccessible() || !objectDescribe.isQueryable()) {
            return new List<DropdownOption>();
        }

        List<DropdownOption> options = new List<DropdownOption>();
        for (Schema.SObjectField fieldToken : objectDescribe.fields.getMap().values()) {
            Schema.DescribeFieldResult fieldDescribe = fieldToken.getDescribe();
            if (!fieldDescribe.isAccessible()) {
                continue;
            }

            if (fieldDescribe.getType() == Schema.DisplayType.Base64 ||
                fieldDescribe.getType() == Schema.DisplayType.Address ||
                fieldDescribe.getType() == Schema.DisplayType.Location) {
                continue;
            }

            String fieldApiName = fieldDescribe.getName();
            Boolean isReference = fieldDescribe.getType() == Schema.DisplayType.Reference;
            String fieldLabel = String.isBlank(fieldDescribe.getLabel())
                ? fieldApiName
                : fieldDescribe.getLabel() + ' (' + fieldApiName + ')';
            options.add(new DropdownOption(fieldLabel, fieldApiName, isReference));
        }

        options.sort();
        return options;
    }

    @AuraEnabled(cacheable=true)
    public static String getParentReferenceField(String childObjectApiName, String parentObjectApiName, String recordId) {
        if (String.isBlank(childObjectApiName) || String.isBlank(parentObjectApiName)) {
            return null;
        }

        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey(childObjectApiName) || !globalDescribe.containsKey(parentObjectApiName)) {
            throw new AuraHandledException('Objet invalide.');
        }

        Schema.DescribeSObjectResult childDescribe = globalDescribe.get(childObjectApiName).getDescribe();
        if (!childDescribe.isAccessible() || !childDescribe.isQueryable()) {
            return null;
        }

        List<String> matchingReferenceFields = new List<String>();
        for (Schema.SObjectField fieldToken : childDescribe.fields.getMap().values()) {
            Schema.DescribeFieldResult fieldDescribe = fieldToken.getDescribe();
            if (fieldDescribe.getType() != Schema.DisplayType.Reference || !fieldDescribe.isAccessible()) {
                continue;
            }

            for (Schema.SObjectType referencedType : fieldDescribe.getReferenceTo()) {
                if (referencedType.getDescribe().getName() == parentObjectApiName) {
                    matchingReferenceFields.add(fieldDescribe.getName());
                    break;
                }
            }
        }

        if (matchingReferenceFields.isEmpty()) {
            return null;
        }

        if (matchingReferenceFields.size() == 1 || String.isBlank(recordId)) {
            matchingReferenceFields.sort();
            return matchingReferenceFields[0];
        }

        for (String candidateField : matchingReferenceFields) {
            try {
                String probeQuery = 'SELECT Id FROM ' + childObjectApiName +
                    ' WHERE ' + candidateField + ' = :recordId WITH SECURITY_ENFORCED LIMIT 1';
                List<SObject> probeResult = Database.query(probeQuery);
                if (!probeResult.isEmpty()) {
                    return candidateField;
                }
            } catch (Exception ex) {
                // Skip candidate and continue probing.
            }
        }

        matchingReferenceFields.sort();
        return matchingReferenceFields[0];
    }

    @AuraEnabled(cacheable=true)
    public static List<SObject> getRelatedRecords(String recordId, String sObjectName, String parentField, List<String> fieldNames, String orderBy) {
        if (String.isBlank(sObjectName) || fieldNames == null || fieldNames.isEmpty()) {
            return new List<SObject>();
        }

        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey(sObjectName)) {
            throw new AuraHandledException('Objet invalide : ' + sObjectName);
        }

        Schema.DescribeSObjectResult objectDescribe = globalDescribe.get(sObjectName).getDescribe();
        Map<String, Schema.SObjectField> objectFields = objectDescribe.fields.getMap();

        List<String> validFieldNames = new List<String>();
        for (String fieldName : fieldNames) {
            if (String.isBlank(fieldName)) {
                continue;
            }

            if (fieldName.contains('.')) {
                validFieldNames.add(fieldName);
                continue;
            }

            if (objectFields.containsKey(fieldName)) {
                Schema.DescribeFieldResult fieldDescribe = objectFields.get(fieldName).getDescribe();
                if (fieldDescribe.isAccessible()) {
                    validFieldNames.add(fieldName);
                }
            }
        }

        if (validFieldNames.isEmpty()) {
            throw new AuraHandledException('Aucun champ valide et accessible dans la configuration.');
        }

        if (!validFieldNames.contains('Id')) {
            validFieldNames.add('Id');
        }

        try {
            String query = 'SELECT ' + String.join(validFieldNames, ',') +
                           ' FROM ' + sObjectName;

            if (String.isNotBlank(parentField) && String.isNotBlank(recordId) && objectFields.containsKey(parentField)) {
                query += ' WHERE ' + parentField + ' = :recordId';
            }

            query += ' WITH SECURITY_ENFORCED';

            String orderClause = String.isBlank(orderBy) ? 'CreatedDate DESC' : orderBy;
            String sanitizedOrderClause = sanitizeOrderByClause(orderClause, objectFields);
            if (String.isNotBlank(sanitizedOrderClause)) {
                query += ' ORDER BY ' + sanitizedOrderClause;
            }

            query += ' LIMIT 50';
            return Database.query(query);
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors de la récupération des enregistrements : ' + e.getMessage());
        }
    }

    private static String sanitizeOrderByClause(String orderBy, Map<String, Schema.SObjectField> objectFields) {
        if (String.isBlank(orderBy)) {
            return null;
        }

        List<String> parts = orderBy.trim().split('\\s+');
        if (parts.isEmpty()) {
            return null;
        }

        String fieldName = parts[0];
        if (!objectFields.containsKey(fieldName)) {
            return 'CreatedDate DESC';
        }

        String direction = 'ASC';
        if (parts.size() > 1) {
            String providedDirection = parts[1].toUpperCase();
            if (providedDirection == 'ASC' || providedDirection == 'DESC') {
                direction = providedDirection;
            }
        }

        return fieldName + ' ' + direction;
    }
}