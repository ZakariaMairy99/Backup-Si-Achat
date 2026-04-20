public with sharing class AppelOffreSearchService {

    public static AppelOffreRouterResult searchByObject(
        String objectApiName,
        String keyword,
        String recordName,
        String status,
        String recordTypeName,
        Integer maxResultsInput
    ) {
        AppelOffreRouterResult res = new AppelOffreRouterResult();
        res.objectApiName = objectApiName;

        try {
            Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectApiName);
            if (objectType == null) {
                throw new CustomException('Objet invalide: ' + objectApiName);
            }
            Map<String, Schema.SObjectField> fieldMap = objectType.getDescribe().fields.getMap();
            Boolean hasRecordType = fieldMap.containsKey('RecordTypeId');

            String statusField;
            try {
                statusField = ObjectUtils.getStatusFieldApiName(objectApiName);
            } catch (Exception ex) {
                statusField = null;
            }

            Integer maxResults = maxResultsInput != null ? maxResultsInput : 10;
            if (maxResults < 1) {
                maxResults = 1;
            }
            if (maxResults > 50) {
                maxResults = 50;
            }

            String soql = 'SELECT Id, Name, CreatedDate';
            if (!String.isBlank(statusField)) {
                soql += ', ' + statusField;
            }
            if (hasRecordType) {
                soql += ', RecordType.DeveloperName';
            }
            soql += ' FROM ' + objectApiName;

            List<String> whereClause = new List<String>();
            String keywordLike = !String.isBlank(keyword) ? '%' + keyword.trim() + '%' : null;
            String targetName = !String.isBlank(recordName) ? recordName.trim() : null;
            String targetStatus = status;
            String targetRecordType = !String.isBlank(recordTypeName) ? recordTypeName.trim() : null;

            if (!String.isBlank(keywordLike)) {
                whereClause.add('Name LIKE :keywordLike');
            }
            if (!String.isBlank(targetName)) {
                whereClause.add('Name = :targetName');
            }
            if (!String.isBlank(targetStatus) && !String.isBlank(statusField)) {
                whereClause.add(statusField + ' = :targetStatus');
            }
            if (!String.isBlank(targetRecordType)) {
                if (!hasRecordType) {
                    throw new CustomException('L\'objet ' + objectApiName + ' ne supporte pas le filtrage par Record Type.');
                }
                whereClause.add('RecordType.DeveloperName = :targetRecordType');
            }

            if (!whereClause.isEmpty()) {
                soql += ' WHERE ' + String.join(whereClause, ' AND ');
            }

            soql += ' ORDER BY LastModifiedDate DESC LIMIT ' + maxResults;

            List<SObject> records = Database.query(soql);
            List<Map<String, Object>> rows = new List<Map<String, Object>>();
            for (SObject rec : records) {
                Map<String, Object> row = new Map<String, Object>();
                row.put('id', rec.get('Id'));
                row.put('name', rec.get('Name'));
                row.put('createdDate', rec.get('CreatedDate'));
                if (!String.isBlank(statusField)) {
                    row.put('status', rec.get(statusField));
                }
                if (hasRecordType) {
                    SObject rt = rec.getSObject('RecordType');
                    row.put('recordTypeName', rt != null ? rt.get('DeveloperName') : null);
                }
                rows.add(row);
            }

            res.success = true;
            res.totalFound = records.size();
            res.firstRecordId = records.isEmpty() ? null : String.valueOf(records[0].get('Id'));
            res.recordsJson = JSON.serialize(rows);
            res.message = records.isEmpty()
                ? 'Aucun résultat trouvé pour ' + objectApiName + '.'
                : records.size() + ' résultat(s) trouvé(s) pour ' + objectApiName + '.';
        } catch (Exception e) {
            res.success = false;
            res.totalFound = 0;
            res.message = 'ERREUR: ' + e.getMessage();
        }

        return res;
    }
}