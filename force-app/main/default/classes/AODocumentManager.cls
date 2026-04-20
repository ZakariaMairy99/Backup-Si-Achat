public with sharing class AODocumentManager {
    private static final String OBJECT_API_NAME = 'Appel_Offres__c';
    private static final String FIELD_API_NAME = 'TECH_DocumentsAO__c';

    @AuraEnabled
    public static String addCustomDocument(
        Id aoId,
        String fileName,
        String contentDocumentId,
        String contentDocumentLinkId
    ) {
        if (aoId == null || String.isBlank(fileName) || String.isBlank(contentDocumentId)) {
            throw new AuraHandledException('aoId, fileName and contentDocumentId are required.');
        }

        Schema.DescribeSObjectResult objectDescribe = getObjectDescribe();
        Schema.DescribeFieldResult fieldDescribe = getFieldDescribe(objectDescribe);
        if (!objectDescribe.isAccessible() || !fieldDescribe.isAccessible()) {
            throw new AuraHandledException('Vous n\'avez pas l\'accès nécessaire pour lire les documents AO.');
        }
        if (!objectDescribe.isUpdateable() || !fieldDescribe.isUpdateable()) {
            throw new AuraHandledException('Vous n\'avez pas l\'accès nécessaire pour modifier les documents AO.');
        }

        SObject aoRecord = fetchAoRecord(aoId);
        List<Object> documents = parseDocumentsJson((String) aoRecord.get(FIELD_API_NAME));
        documents.add(buildDocumentEntry(aoId, fileName, contentDocumentId, contentDocumentLinkId));

        String updatedJson = JSON.serialize(documents);
        aoRecord.put(FIELD_API_NAME, updatedJson);
        update aoRecord;

        return updatedJson;
    }

    @AuraEnabled(cacheable=true)
    public static String getCustomDocuments(Id aoId) {
        if (aoId == null) {
            throw new AuraHandledException('AO Id is required.');
        }

        Schema.DescribeSObjectResult objectDescribe = getObjectDescribe();
        Schema.DescribeFieldResult fieldDescribe = getFieldDescribe(objectDescribe);
        if (!objectDescribe.isAccessible() || !fieldDescribe.isAccessible()) {
            throw new AuraHandledException('Vous n\'avez pas l\'accès nécessaire pour lire les documents AO.');
        }

        SObject aoRecord = fetchAoRecord(aoId);
        String documentsJson = (String) aoRecord.get(FIELD_API_NAME);
        return String.isBlank(documentsJson) ? '[]' : documentsJson;
    }

    private static Schema.DescribeSObjectResult getObjectDescribe() {
        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(OBJECT_API_NAME);
        if (objectType == null) {
            throw new AuraHandledException('Objet introuvable : ' + OBJECT_API_NAME);
        }
        return objectType.getDescribe();
    }

    private static Schema.DescribeFieldResult getFieldDescribe(Schema.DescribeSObjectResult objectDescribe) {
        Schema.SObjectField fieldToken = objectDescribe.fields.getMap().get(FIELD_API_NAME);
        if (fieldToken == null) {
            throw new AuraHandledException('Champ introuvable : ' + FIELD_API_NAME);
        }
        return fieldToken.getDescribe();
    }

    private static SObject fetchAoRecord(Id aoId) {
        String soql =
            'SELECT Id, ' + FIELD_API_NAME +
            ' FROM ' + OBJECT_API_NAME +
            ' WHERE Id = \'' + String.escapeSingleQuotes(String.valueOf(aoId)) + '\' LIMIT 1';
        List<SObject> records = Database.query(soql);
        if (records.isEmpty()) {
            throw new AuraHandledException('Aucun AO trouvé pour l\'identifiant ' + aoId + '.');
        }
        return records[0];
    }

    private static List<Object> parseDocumentsJson(String documentsJson) {
        if (String.isBlank(documentsJson)) {
            return new List<Object>();
        }

        try {
            List<Object> parsed = (List<Object>) JSON.deserializeUntyped(documentsJson);
            return parsed == null ? new List<Object>() : parsed;
        } catch (Exception e) {
            System.debug('Invalid TECH_DocumentsAO__c JSON, resetting list: ' + e.getMessage());
        }

        return new List<Object>();
    }

    private static Map<String, Object> buildDocumentEntry(
        Id aoId,
        String fileName,
        String contentDocumentId,
        String contentDocumentLinkId
    ) {
        return new Map<String, Object>{
            'recordId' => aoId,
            'fileName' => fileName,
            'contentDocumentId' => contentDocumentId,
            'contentDocumentLinkId' => contentDocumentLinkId,
            'createdBy' => UserInfo.getUserId(),
            'createdDate' => Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
        };
    }
}