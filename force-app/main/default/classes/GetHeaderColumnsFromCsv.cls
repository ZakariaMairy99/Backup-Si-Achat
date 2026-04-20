public with sharing class GetHeaderColumnsFromCsv {
    public class Input {
        @InvocableVariable(label='Decoded CSV text (full file)')
        public String csvText;
    }
    public class Output {
        @InvocableVariable(label='Header columns JSON array (["A","B"])')
        public String columnsJson;
    }

    @InvocableMethod(label='Get Header Columns JSON from CSV')
    public static List<Output> getHeaderColumns(List<Input> requests) {
        List<Output> outputs = new List<Output>();
        if (requests == null) return outputs;
        for (Input req : requests) {
            Output o = new Output();
            try {
                String csv = req == null || req.csvText == null ? '' : req.csvText;
                // Normalize common newline types to '\n'
                csv = csv.replace('\r\n', '\n').replace('\r', '\n');
                // Also normalize Unicode line separators if present
                csv = csv.replace('\u2028', '\n').replace('\u2029', '\n');
                // Remove BOM if present
                csv = csv.replace('\uFEFF', '');

                // Trim leading blank lines
                while (csv != null && csv.startsWith('\n')) {
                    csv = csv.substring(1);
                }

                // Get the first line only
                Integer idx = csv == null ? -1 : csv.indexOf('\n');
                String headerLine = (idx == -1) ? (csv == null ? '' : csv) : csv.substring(0, idx);

                // Split header using CSV-aware splitter
                List<String> cols = splitCsvLine(headerLine);

                // Remove empty/blank header tokens and trim
                List<String> filtered = new List<String>();
                for (String c : cols) {
                    if (c != null) {
                        String t = String.valueOf(c).trim();
                        if (t != '') {
                            // remove any lingering BOM on individual token just in case
                            t = t.replace('\uFEFF', '');
                            filtered.add(t);
                        }
                    }
                }

                // Build JSON array
                o.columnsJson = JSON.serialize(filtered);
            } catch (Exception ex) {
                // On any error return empty array
                o.columnsJson = '[]';
                System.debug('GetHeaderColumnsFromCsv error: ' + ex.getMessage());
            }
            outputs.add(o);
        }
        return outputs;
    }

    // CSV splitter handling quotes and escaped quotes
    private static List<String> splitCsvLine(String line) {
        List<String> cols = new List<String>();
        if (line == null) return cols;
        String cur = '';
        Boolean inQuotes = false;
        Integer len = line.length();
        for (Integer i = 0; i < len; i++) {
            String c = line.substring(i, i+1);
            if (c == '"') {
                // Handle doubled quotes inside quoted field
                if (inQuotes && i + 1 < len && line.substring(i+1, i+2) == '"') {
                    cur += '"';
                    i++; // skip the escaped quote
                } else {
                    inQuotes = !inQuotes;
                }
            } else if (c == ',' && !inQuotes) {
                cols.add(unquoteAndTrim(cur));
                cur = '';
            } else {
                cur += c;
            }
        }
        cols.add(unquoteAndTrim(cur));
        return cols;
    }

    private static String unquoteAndTrim(String s) {
        if (s == null) return '';
        String t = s.trim();
        if (t.length() >= 2 && t.startsWith('"') && t.endsWith('"')) {
            t = t.substring(1, t.length() - 1);
            t = t.replace('""', '"');
        }
        return t;
    }
}