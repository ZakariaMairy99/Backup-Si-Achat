public with sharing class DynamicComboboxController {

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getRecords(
        String sObjectName,
        String labelField,
        String whereClause,
        Boolean distinct
    ) {
        List<Map<String, String>> results = new List<Map<String, String>>();

        if (String.isBlank(sObjectName) || String.isBlank(labelField)) return results;

        // Trim potential trailing spaces from config
        sObjectName = sObjectName.trim();
        labelField = labelField.trim();

        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        if (!gd.containsKey(sObjectName)) return results;

        Schema.SObjectType st = gd.get(sObjectName);
        Map<String, Schema.SObjectField> fieldsMap = st.getDescribe().fields.getMap();

        // If the requested labelField is a picklist (by API name), return picklist entries
        if (fieldsMap.containsKey(labelField)) {
            Schema.DescribeFieldResult fd = fieldsMap.get(labelField).getDescribe();
            if (fd.getType() == Schema.DisplayType.PICKLIST || fd.getType() == Schema.DisplayType.MULTIPICKLIST) {
                for (Schema.PicklistEntry pe : fd.getPicklistValues()) {
                    results.add(new Map<String, String>{'label' => pe.getLabel(), 'value' => pe.getValue()});
                }
                return results;
            }
        }

        // If distinct requested, return grouped distinct values for the field
        if (distinct == true) {
            if (!fieldsMap.containsKey(labelField)) return results;
            try {
                String q = 'SELECT ' + labelField + ' FROM ' + sObjectName + ' WHERE ' + labelField + ' != null GROUP BY ' + labelField + ' ORDER BY ' + labelField;
                if (String.isNotBlank(whereClause)) {
                    q = 'SELECT ' + labelField + ' FROM ' + sObjectName + ' WHERE ' + labelField + ' != null AND (' + whereClause + ') GROUP BY ' + labelField + ' ORDER BY ' + labelField;
                }
                List<AggregateResult> ag = Database.query(q);
                for (AggregateResult ar : ag) {
                    Object v = ar.get(labelField);
                    if (v != null) {
                        String vs = String.valueOf(v);
                        results.add(new Map<String, String>{'label' => vs, 'value' => vs});
                    }
                }
            } catch (Exception ex) {
                // ignore and return empty
            }
            return results;
        }

        // If labelField wasn't an API name, try to match by field label (user-friendly input)
        if (!fieldsMap.containsKey(labelField)) {
            for (String apiName : fieldsMap.keySet()) {
                Schema.DescribeFieldResult fd = fieldsMap.get(apiName).getDescribe();
                if (fd.getLabel() != null && String.valueOf(fd.getLabel()).equalsIgnoreCase(labelField)) {
                    // If this field is a picklist, return its values
                    if (fd.getType() == Schema.DisplayType.PICKLIST || fd.getType() == Schema.DisplayType.MULTIPICKLIST) {
                        for (Schema.PicklistEntry pe : fd.getPicklistValues()) {
                            results.add(new Map<String, String>{'label' => pe.getLabel(), 'value' => pe.getValue()});
                        }
                        return results;
                    }
                    // Otherwise treat this apiName as the labelField for querying
                    labelField = apiName;
                    break;
                }
            }
        }

        // Final validation: fallback to Name if the chosen labelField is invalid
        if (!fieldsMap.containsKey(labelField)) {
            if (fieldsMap.containsKey('Name')) labelField = 'Name';
            else return results;
        }

        String soql = 'SELECT Id, ' + labelField + ' FROM ' + sObjectName;
        if (String.isNotBlank(whereClause)) {
            soql += ' WHERE ' + whereClause;
        }

        List<SObject> records = Database.query(soql);
        for (SObject r : records) {
            Object val = null;
            try { val = r.get(labelField); } catch (Exception e) { val = null; }
            results.add(new Map<String, String>{
                'label' => val == null ? '' : String.valueOf(val),
                'value' => String.valueOf(r.get('Id'))
            });
        }

        return results;
    }
}