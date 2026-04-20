public with sharing class GetContentVersionBase64 {
    public class Input {
        @InvocableVariable(label='ContentVersion Id (068...)')
        public String contentVersionId;
    }
    public class Output {
        @InvocableVariable(label='Base64 string of VersionData')
        public String base64Text;
        @InvocableVariable(label='Error message (if any)')
        public String errorMessage;
    }

    // Max allowed file size to encode (in bytes). Adjust as needed.
    private static final Integer MAX_BYTES = 5 * 1024 * 1024; // 5 MB

    @InvocableMethod(label='Get ContentVersion Base64')
    public static List<Output> getBase64(List<Input> requests) {
        List<Output> results = new List<Output>();
        if (requests == null) return results;

        // Collect and validate ids
        Set<Id> ids = new Set<Id>();
        for (Input r : requests) {
            if (r == null || String.isBlank(r.contentVersionId)) continue;
            try {
                Id cid = (Id) r.contentVersionId;
                ids.add(cid);
            } catch (Exception ex) {
                // skip invalid id - we'll return an error for that item later
            }
        }

        Map<Id, ContentVersion> cvs = new Map<Id, ContentVersion>();
        if (!ids.isEmpty()) {
            // Query VersionData - beware size of blob as noted
            cvs = new Map<Id, ContentVersion>([
                SELECT Id, VersionData
                FROM ContentVersion
                WHERE Id IN :ids
            ]);
        }

        for (Input r : requests) {
            Output o = new Output();
            o.base64Text = '';
            o.errorMessage = '';

            if (r == null || String.isBlank(r.contentVersionId)) {
                o.errorMessage = 'No ContentVersion Id provided';
                results.add(o);
                continue;
            }

            Id idVal = null;
            try {
                idVal = (Id) r.contentVersionId;
            } catch (Exception ex) {
                o.errorMessage = 'Invalid ContentVersion Id format';
                results.add(o);
                continue;
            }

            ContentVersion cv = cvs.get(idVal);
            if (cv == null) {
                o.errorMessage = 'ContentVersion not found or inaccessible: ' + String.valueOf(r.contentVersionId);
                results.add(o);
                continue;
            }

            if (cv.VersionData == null) {
                o.errorMessage = 'No VersionData available for ContentVersion: ' + String.valueOf(r.contentVersionId);
                results.add(o);
                continue;
            }

            try {
                Integer blobSize = cv.VersionData.size();
                if (blobSize > MAX_BYTES) {
                    o.errorMessage = 'File too large to encode (' + blobSize + ' bytes). Max allowed: ' + MAX_BYTES + ' bytes.';
                    results.add(o);
                    continue;
                }
                o.base64Text = EncodingUtil.base64Encode(cv.VersionData);
            } catch (Exception ex) {
                o.errorMessage = 'Encoding failed: ' + ex.getMessage();
            }

            results.add(o);
        }

        return results;
    }
}