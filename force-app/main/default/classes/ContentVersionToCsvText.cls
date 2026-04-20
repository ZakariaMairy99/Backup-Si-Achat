public with sharing class ContentVersionToCsvText {
    public class Input {
        @InvocableVariable public String contentVersionId;
    }
    public class Output {
        @InvocableVariable public String csvText;
    }
    @InvocableMethod(label='Get decoded CSV from ContentVersion Id')
    public static List<Output> toCsv(List<Input> requests) {
        List<Output> results = new List<Output>();
        if (requests == null) return results;
        Set<Id> ids = new Set<Id>();
        for (Input r : requests) if (r != null && !String.isBlank(r.contentVersionId)) ids.add((Id)r.contentVersionId);
        Map<Id, ContentVersion> cvs = new Map<Id, ContentVersion>();
        if (!ids.isEmpty()) {
            cvs = new Map<Id, ContentVersion>([SELECT Id, VersionData FROM ContentVersion WHERE Id IN :ids]);
        }
        for (Input r : requests) {
            Output o = new Output();
            if (r == null || String.isBlank(r.contentVersionId)) { results.add(o); continue; }
            ContentVersion cv = cvs.get((Id)r.contentVersionId);
            if (cv != null && cv.VersionData != null) {
                try {
                    o.csvText = cv.VersionData.toString();
                } catch (Exception ex) {
                    // Fallback: base64 decode then toString
                    try {
                        o.csvText = EncodingUtil.base64Decode(EncodingUtil.base64Encode(cv.VersionData)).toString();
                    } catch (Exception e2) {
                        o.csvText = '';
                    }
                }
            } else {
                o.csvText = '';
            }
            results.add(o);
        }
        return results;
    }
}