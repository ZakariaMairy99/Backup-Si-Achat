public with sharing class CSVHeaderParser {
    @InvocableMethod(label='Parse CSV Header Row (to JSON)')
    public static List<Output> parse(List<Input> reqs){
        List<Output> outs = new List<Output>();
        for(Input r : reqs){
            Output o = new Output();
            if (r.headerRow == null) {
                o.columnsJson = '[]';
                outs.add(o);
                continue;
            }
            // Remove BOM and trim headerRow before splitting
            String hdr = r.headerRow == null ? '' : r.headerRow.replace('\uFEFF', '').trim();
            List<String> cols = splitCsvLine(hdr);
            // build minimal JSON array of strings: ["col1","col2"]
            List<String> quoted = new List<String>();
            for (String col : cols) {
                quoted.add('"' + escapeForJson(col) + '"');
            }
            String json = '[' + String.join(quoted, ',') + ']';
            o.columnsJson = json;
            outs.add(o);
        }
        return outs;
    }

    // Splits a single CSV header line on commas outside quotes, trims, removes surrounding quotes
    private static List<String> splitCsvLine(String line) {
        List<String> cols = new List<String>();
        if (line == null) return cols;
        String cur = '';
        Boolean inQuotes = false;
        Integer len = line.length();
        for (Integer i = 0; i < len; i++){
            String c = line.substring(i, i+1);
            if (c == '"') {
                // handle doubled quotes inside quotes
                if (inQuotes && i+1 < len && line.substring(i+1, i+2) == '"') {
                    cur += '"';
                    i++; // skip next quote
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
        // add last column
        cols.add(unquoteAndTrim(cur));
        return cols;
    }

    private static String unquoteAndTrim(String s) {
        String t = s == null ? '' : s.trim();
        if (t.startsWith('"') && t.endsWith('"') && t.length() >= 2) {
            t = t.substring(1, t.length()-1);
            t = t.replace('""','"');
        }
        return t;
    }

    private static String escapeForJson(String s) {
        if (s == null) return '';
        // very small escape routine
        s = s.replace('\\','\\\\');
        s = s.replace('"','\\"');
        s = s.replace('\n','\\n');
        s = s.replace('\r','\\r');
        return s;
    }

    public class Input {
        @InvocableVariable public String headerRow;
    }
    public class Output {
        // JSON array of strings: ["Column A", "Column B"]
        @InvocableVariable public String columnsJson;
    }
}