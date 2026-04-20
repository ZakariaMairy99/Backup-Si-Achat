public with sharing class GenericLightningTableController {

    public class ColumnDef {
        @AuraEnabled public String label;
        @AuraEnabled public String fieldName;     
        @AuraEnabled public String type;          
        @AuraEnabled public Boolean sortable;
        @AuraEnabled public Map<String, Object> typeAttributes; 
    }

    public class TableResponse {
        @AuraEnabled public List<ColumnDef> columns;
        @AuraEnabled public List<Map<String, Object>> rows;
    }


    @AuraEnabled(cacheable=true)
    public static TableResponse getTableData(
        String childObjectApiName,
        String fieldSetName,
        Id parentRecordId,
        String parentFieldApiName,
        Integer limitSize
    ) {
        return buildTable(childObjectApiName, fieldSetName, parentRecordId, parentFieldApiName, limitSize, null);
    }

    @AuraEnabled(cacheable=true)
    public static TableResponse getTableDataWithExtras(
        String childObjectApiName,
        String fieldSetName,
        Id parentRecordId,
        String parentFieldApiName,
        Integer limitSize,
        List<String> extraFieldPaths
    ) {
        return buildTable(childObjectApiName, fieldSetName, parentRecordId, parentFieldApiName, limitSize, extraFieldPaths);
    }

    private static TableResponse buildTable(
        String childObjectApiName,
        String fieldSetName,
        Id parentRecordId,
        String parentFieldApiName,
        Integer limitSize,
        List<String> extraFieldPaths
    ) {
        if (String.isBlank(childObjectApiName) || String.isBlank(fieldSetName)) {
            return emptyResp();
        }
        if (limitSize == null || limitSize <= 0 || limitSize > 2000) limitSize = 200;

        validateApiToken(childObjectApiName, 'childObjectApiName');
        validateApiToken(fieldSetName, 'fieldSetName');

        Schema.SObjectType sObjType = Schema.getGlobalDescribe().get(childObjectApiName);
        if (sObjType == null) {
            throw new AuraHandledException('Unknown object: ' + childObjectApiName);
        }

        Schema.DescribeSObjectResult dsr = sObjType.getDescribe();
        if (!dsr.isAccessible() || !dsr.isQueryable()) {
            throw new AuraHandledException('Object not accessible/queryable: ' + childObjectApiName);
        }

  
        Map<String, Schema.FieldSet> fsMap = dsr.fieldSets.getMap();
        Schema.FieldSet fs = (fsMap != null) ? fsMap.get(fieldSetName) : null;
        if (fs == null) {
            throw new AuraHandledException('Unknown field set: ' + fieldSetName + ' on ' + childObjectApiName);
        }

        Boolean hasParentFilter = (parentRecordId != null && !String.isBlank(parentFieldApiName));
        if (hasParentFilter) {
            validateApiToken(parentFieldApiName, 'parentFieldApiName');

            Schema.SObjectField parentField = dsr.fields.getMap().get(parentFieldApiName);
            if (parentField == null) {
                throw new AuraHandledException('Unknown parent field: ' + parentFieldApiName);
            }
            Schema.DescribeFieldResult pfDesc = parentField.getDescribe();
            if (pfDesc.getType() != Schema.DisplayType.REFERENCE) {
                throw new AuraHandledException('Parent field must be a lookup/master-detail: ' + parentFieldApiName);
            }
        }

        List<String> selectParts = new List<String>{ 'Id' };
        List<ColumnDef> cols = new List<ColumnDef>();
        List<Schema.FieldSetMember> members = fs.getFields();

        Boolean needsCurrencyIso = false;


        for (Schema.FieldSetMember m : members) {
            String fieldPath = m.getFieldPath(); 
            if (String.isBlank(fieldPath)) continue;

            String colLabel = m.getLabel();
            ColumnDef c = new ColumnDef();
            c.label = colLabel;
            c.sortable = false;
            c.typeAttributes = null;

            if (!fieldPath.contains('.')) {
                Schema.SObjectField f = dsr.fields.getMap().get(fieldPath);
                if (f == null) continue;

                Schema.DescribeFieldResult fd = f.getDescribe();

                if (fd.getType() == Schema.DisplayType.REFERENCE) {
                    String relName = fd.getRelationshipName();
                    if (!String.isBlank(relName)) {
                        selectParts.add(relName + '.Name');
                        c.fieldName = relName + '_Name';
                        c.type = 'text';
                    } else {
                        selectParts.add(fieldPath);
                        c.fieldName = fieldPath;
                        c.type = 'text';
                    }
                } else {
                    selectParts.add(fieldPath);
                    c.fieldName = fieldPath;
                    c.type = mapToDatatableType(fd.getType());

                    if (fd.getType() == Schema.DisplayType.CURRENCY) {
                        needsCurrencyIso = true;
                        c.typeAttributes = new Map<String, Object>{
                            'currencyCode' => new Map<String, Object>{ 'fieldName' => 'CurrencyIsoCode' }
                        };
                    }
                }
            } else {
                selectParts.add(fieldPath);
                c.fieldName = fieldPath.replace('.', '_');
                c.type = 'text';
            }

            cols.add(c);
        }

        List<String> safeExtras = new List<String>();
        if (extraFieldPaths != null) {
            for (String p : extraFieldPaths) {
                if (String.isBlank(p)) continue;
                validateFieldPath(p, 'extraFieldPaths'); // allows dotted paths
                if (!selectParts.contains(p)) selectParts.add(p);
                safeExtras.add(p);
            }
        }

        if (needsCurrencyIso && !selectParts.contains('CurrencyIsoCode')) {
            selectParts.add('CurrencyIsoCode');
        }

        String soql =
            'SELECT ' + String.join(selectParts, ', ') +
            ' FROM ' + childObjectApiName;

        if (hasParentFilter) {
            soql += ' WHERE ' + parentFieldApiName + ' = :parentRecordId';
        }

        soql += ' WITH USER_MODE';
        soql += ' ORDER BY CreatedDate DESC';
        soql += ' LIMIT ' + limitSize;

        List<SObject> records = Database.query(soql);

        List<Map<String, Object>> rows = new List<Map<String, Object>>();
        for (SObject r : records) {
            Map<String, Object> row = new Map<String, Object>();
            row.put('Id', r.get('Id'));
            if (needsCurrencyIso) row.put('CurrencyIsoCode', r.get('CurrencyIsoCode'));

            // Fieldset columns values
            for (ColumnDef c : cols) {
                Object v;

                if (c.fieldName != null && c.fieldName.endsWith('_Name') && c.fieldName.contains('__r_')) {
                    String rel = c.fieldName.substring(0, c.fieldName.length() - '_Name'.length());
                    SObject relObj = r.getSObject(rel);
                    v = (relObj != null) ? relObj.get('Name') : null;

                } else if (c.fieldName != null && c.fieldName.endsWith('_Name') && !c.fieldName.contains('__r_')) {
                    String rel = c.fieldName.substring(0, c.fieldName.length() - '_Name'.length());
                    SObject relObj = r.getSObject(rel);
                    v = (relObj != null) ? relObj.get('Name') : null;

                } else if (c.fieldName != null && c.fieldName.contains('_')) {
                    String maybePath = c.fieldName.replace('_', '.');
                    if (selectParts.contains(maybePath)) {
                        v = getByPath(r, maybePath);
                    } else {
                        v = r.get(c.fieldName);
                    }

                } else {
                    v = r.get(c.fieldName);
                }

                row.put(c.fieldName, v);
            }


            for (String p : safeExtras) {
                String flatKey = p.replace('.', '_'); 
                Object v = p.contains('.') ? getByPath(r, p) : r.get(p);
                row.put(flatKey, v);
            }

            rows.add(row);
        }

        TableResponse resp = new TableResponse();
        resp.columns = cols;
        resp.rows = rows;
        return resp;
    }

    @AuraEnabled
    public static void deleteRecord(String objectApiName, Id recordId) {
        if (String.isBlank(objectApiName) || recordId == null) return;

        validateApiToken(objectApiName, 'objectApiName');

        Schema.SObjectType sObjType = Schema.getGlobalDescribe().get(objectApiName);
        if (sObjType == null) throw new AuraHandledException('Unknown object: ' + objectApiName);

        Schema.DescribeSObjectResult dsr = sObjType.getDescribe();
        if (!dsr.isDeletable()) throw new AuraHandledException('Object not deletable: ' + objectApiName);

        SObject toDelete = sObjType.newSObject();
        toDelete.put('Id', recordId);
        delete toDelete;
    }

 

    private static TableResponse emptyResp() {
        TableResponse r = new TableResponse();
        r.columns = new List<ColumnDef>();
        r.rows = new List<Map<String, Object>>();
        return r;
    }

    private static void validateApiToken(String token, String label) {

        if (String.isBlank(token) || !Pattern.matches('^[a-zA-Z0-9_]+$', token)) {
            throw new AuraHandledException('Invalid ' + label + ': ' + token);
        }
    }

    private static void validateFieldPath(String path, String label) {
        if (String.isBlank(path) || !Pattern.matches('^[a-zA-Z0-9_]+(\\.[a-zA-Z0-9_]+)*$', path)) {
            throw new AuraHandledException('Invalid ' + label + ': ' + path);
        }
    }

    private static String mapToDatatableType(Schema.DisplayType t) {
        if (t == Schema.DisplayType.BOOLEAN) return 'boolean';
        if (t == Schema.DisplayType.CURRENCY) return 'currency';
        if (t == Schema.DisplayType.DATE) return 'date';
        if (t == Schema.DisplayType.DATETIME) return 'date';
        if (t == Schema.DisplayType.DOUBLE || t == Schema.DisplayType.INTEGER || t == Schema.DisplayType.LONG) return 'number';
        if (t == Schema.DisplayType.PERCENT) return 'percent';
        if (t == Schema.DisplayType.EMAIL) return 'email';
        if (t == Schema.DisplayType.PHONE) return 'phone';
        if (t == Schema.DisplayType.URL) return 'url';
        return 'text';
    }

    private static Object getByPath(SObject root, String path) {
        if (root == null || String.isBlank(path)) return null;
        List<String> parts = path.split('\\.');
        SObject current = root;
        for (Integer i = 0; i < parts.size(); i++) {
            String p = parts[i];
            if (i == parts.size() - 1) {
                return current.get(p);
            }
            current = current.getSObject(p);
            if (current == null) return null;
        }
        return null;
    }
}