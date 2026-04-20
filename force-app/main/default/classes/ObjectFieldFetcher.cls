public with sharing class ObjectFieldFetcher {
    @InvocableMethod(label='Get SObject Fields (JSON)')
    public static List<FieldOutput> getFields(List<FieldInput> inputs) {
        List<FieldOutput> outs = new List<FieldOutput>();
        for (FieldInput inReq : inputs) {
            FieldOutput out = new FieldOutput();
            if (String.isBlank(inReq.sObjectApiName)) {
                out.fieldsJson = '[]';
                outs.add(out);
                continue;
            }
            try {
                Schema.SObjectType t = Schema.getGlobalDescribe().get(inReq.sObjectApiName);
                if (t == null) {
                    out.fieldsJson = '[]';
                    outs.add(out);
                    continue;
                }
                Map<String, Schema.SObjectField> fieldMap = t.getDescribe().fields.getMap();
                List<String> fieldJsonPieces = new List<String>();
                for (String fieldApiName : fieldMap.keySet()) {
                    Schema.DescribeFieldResult fd = fieldMap.get(fieldApiName).getDescribe();
                    // Filter out non-accessible or system fields or auto-number or formulas, adjust as needed
                    if (!fd.isAccessible()) continue;
                    if (fd.isCalculated()) continue;
                    if (fd.isAutoNumber()) continue;
                    // You may want to filter by type or other flags
                    String label = fd.getLabel();
                    // Use the describe result name to preserve canonical API name casing
                    String api = fd.getName();
                    // Build JSON object: {"label":"Account Name","apiName":"Account_Name__c"}
                    String piece = '{"label":"' + escapeForJson(label) + '","apiName":"' + escapeForJson(api) + '"}';
                    fieldJsonPieces.add(piece);
                }
                out.fieldsJson = '[' + String.join(fieldJsonPieces, ',') + ']';
            } catch (Exception ex) {
                out.fieldsJson = '[]';
            }
            outs.add(out);
        }
        return outs;
    }

    private static String escapeForJson(String s) {
        if (s == null) return '';
        s = s.replace('\\','\\\\');
        s = s.replace('"','\\"');
        s = s.replace('\n','\\n');
        s = s.replace('\r','\\r');
        return s;
    }

    public class FieldInput {
        @InvocableVariable(label='sObject API Name (ex: Budget__c)') public String sObjectApiName;
    }

    public class FieldOutput {
        @InvocableVariable(label='fields JSON: [{ "label": "...", "apiName": "..." }]') public String fieldsJson;
    }
}