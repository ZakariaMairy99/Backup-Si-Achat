public with sharing class AOUploadMtdFileJsonSerializer {

    public class Request {
        @InvocableVariable
        public String unused; // no input required for this invocable
    }

    @InvocableMethod(label='Serialize AO Upload Files to JSON')
    public static List<String> serializeAllInvocable(List<Request> requests){
        // Invocable methods must return List<String>; ignore input and return JSON as single element
        String json = serializeAll();
        return new List<String>{ json };
    }

        @AuraEnabled(cacheable=true)
    public static String serializeAll(){
        // Return JSON array of all AO_UploadFile__mdt records with supported fields
        List<AO_UploadFile__mdt> recs = [
            SELECT Id, MasterLabel, DeveloperName, Object__c, Type_de_Fichier__c, Type_de_Document__c, Description__c
            FROM AO_UploadFile__mdt
            ORDER BY MasterLabel ASC NULLS LAST, DeveloperName ASC
        ];
        // Group by Type_de_Document__c and build grouped payload
        Map<String, List<Map<String,Object>>> groups = new Map<String, List<Map<String,Object>>>();
        for(AO_UploadFile__mdt r : recs){
            String docType = r.Type_de_Document__c == null ? 'Autre' : r.Type_de_Document__c;
            Map<String,Object> m = new Map<String,Object>();
            m.put('Id', r.Id);
            // m.put('Description', r.get('Description__c'));
            m.put('Label', r.MasterLabel);
            m.put('Object', r.get('Object__c'));
            m.put('Type de Fichier', r.get('Type_de_Fichier__c'));
            m.put('Type de Document', r.get('Type_de_Document__c'));

            if(!groups.containsKey(docType)) groups.put(docType, new List<Map<String,Object>>());
            groups.get(docType).add(m);
        }

        // Convert groups map to an ordered list of group objects
        List<String> keys = new List<String>(groups.keySet());
        keys.sort();
        List<Map<String,Object>> outGroups = new List<Map<String,Object>>();
        for(String k : keys){
            Map<String,Object> gm = new Map<String,Object>();
            gm.put('Type_de_Document__c', k);
            gm.put('Type de Document', k);
            gm.put('items', groups.get(k));
            outGroups.add(gm);
        }

        return JSON.serialize(outGroups);
    }
}