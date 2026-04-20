public with sharing class CSVDecoder {

    @InvocableMethod(label='Decode CSV Base64')
    public static List<Outputs> decode(List<Inputs> inputList) {
        List<Outputs> results = new List<Outputs>();

        for (Inputs i : inputList) {
            Outputs o = new Outputs();

            if (i == null || String.isBlank(i.base64Input)) {
                o.csvText = '';
                results.add(o);
                continue;
            }

            try {
                // Trim input and remove possible data URL prefix (e.g. "data:text/csv;base64,...")
                String base64 = i.base64Input == null ? '' : i.base64Input.trim();
                if (base64.startsWithIgnoreCase('data:')) {
                    Integer commaIdx = base64.indexOf(',');
                    if (commaIdx > -1) base64 = base64.substring(commaIdx + 1);
                }

                Blob b = EncodingUtil.base64Decode(base64);

                // Explicit UTF-8 decoding
                String csv = (b == null) ? '' : b.toString();

                // Remove UTF-8 BOM if present
                if (!String.isBlank(csv)) {
                    csv = csv.replaceFirst('^\uFEFF|^ï»¿', '');
                }

                // Normalize line endings
                csv = csv.replace('\r\n', '\n').replace('\r', '\n');

                o.csvText = csv;

            } catch (Exception ex) {
                o.csvText = '';
                System.debug('CSVDecoder error: ' + ex.getMessage());
            }

            results.add(o);
        }

        return results;
    }

    public class Inputs {
        @InvocableVariable(required=true)
        public String base64Input;
    }

    public class Outputs {
        @InvocableVariable
        public String csvText;
    }
}