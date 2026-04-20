public with sharing class CSVImporterDiagnostic {
    public class ImportRequest {
        @InvocableVariable(label='CSV Text (decoded)') public String csvText;
        @InvocableVariable(label='Mapping JSON') public String mappingJson;
        @InvocableVariable(label='Target sObject API Name') public String sObjectApiName;
        @InvocableVariable(label='Upsert External Id Field (optional)') public String upsertExternalIdField;
    }

    public class ImportResult {
        @InvocableVariable(label='Total Rows in CSV') public Integer totalRows;
        @InvocableVariable(label='Success Count') public Integer successCount;
        @InvocableVariable(label='Failure Count') public Integer failureCount;
        @InvocableVariable(label='Created/Upserted Record Ids (JSON array)') public String createdIdsJson;
        @InvocableVariable(label='Errors/Diagnostics (JSON array of strings)') public String errorsJson;
    }

    @InvocableMethod(label='Diagnostic CSV Importer')
    public static List<ImportResult> importCsv(List<ImportRequest> requests) {
        List<ImportResult> results = new List<ImportResult>();
        if (requests == null) return results;

        for (ImportRequest req : requests) {
            ImportResult res = new ImportResult();
            res.totalRows = 0;
            res.successCount = 0;
            res.failureCount = 0;
            res.createdIdsJson = '[]';
            res.errorsJson = '[]';

            List<String> diag = new List<String>();

            try {
                if (String.isBlank(req.csvText) || String.isBlank(req.mappingJson) || String.isBlank(req.sObjectApiName)) {
                    diag.add('Missing required input (csvText, mappingJson or sObjectApiName)');
                    res.errorsJson = JSON.serialize(diag);
                    results.add(res);
                    continue;
                }

                // Normalize newlines to '\n'
                String normalized = req.csvText.replace('\r\n', '\n').replace('\r', '\n');

                // Split lines and trim leading/trailing blank lines
                List<String> allLines = normalized.split('\n');
                while (!allLines.isEmpty() && String.isBlank(allLines[0])) allLines.remove(0);
                while (!allLines.isEmpty() && String.isBlank(allLines[allLines.size()-1])) allLines.remove(allLines.size()-1);

                if (allLines.size() <= 1) {
                    diag.add('No data rows found');
                    res.errorsJson = JSON.serialize(diag);
                    results.add(res);
                    continue;
                }

                // Parse header line (remove BOM/trim) and log parsed headers for diagnostics
                String headerLine = allLines[0] == null ? '' : allLines[0].replace('\uFEFF', '').trim();
                List<String> headers = splitCsvLine(headerLine);
                try {
                    diag.add('Parsed headers: ' + String.join(headers, ', '));
                } catch (Exception e) {
                    // ignore
                }

                // Parse mappingJson into Map<header, apiName>
                Map<String, String> headerToApi = new Map<String, String>();
                Object parsed = JSON.deserializeUntyped(req.mappingJson);
                if (parsed instanceof List<Object>) {
                    for (Object o : (List<Object>) parsed) {
                        if (o instanceof Map<String, Object>) {
                            Map<String, Object> m = (Map<String, Object>) o;
                            String csvHeader = (m.containsKey('csvHeader') && m.get('csvHeader') != null) ? String.valueOf(m.get('csvHeader')) : null;
                            String apiName = (m.containsKey('targetApi') && m.get('targetApi') != null) ? String.valueOf(m.get('targetApi')) : null;
                            if (!String.isBlank(csvHeader) && !String.isBlank(apiName)) headerToApi.put(csvHeader, apiName);
                        }
                    }
                }

                if (headerToApi.isEmpty()) {
                    diag.add('No mappings provided');
                    res.errorsJson = JSON.serialize(diag);
                    results.add(res);
                    continue;
                }

                // Build header -> index map
                Map<String, Integer> headerIndex = new Map<String, Integer>();
                for (Integer i = 0; i < headers.size(); i++) headerIndex.put(headers[i], i);

                // Describe sObject and fields
                Schema.SObjectType sType = Schema.getGlobalDescribe().get(req.sObjectApiName);
                if (sType == null) {
                    diag.add('Unknown sObject: ' + req.sObjectApiName);
                    res.errorsJson = JSON.serialize(diag);
                    results.add(res);
                    continue;
                }
                Map<String, Schema.SObjectField> fieldsMap = sType.getDescribe().fields.getMap();
                Map<String, String> fieldsLookup = new Map<String, String>();
                for (String k : fieldsMap.keySet()) fieldsLookup.put(k.toLowerCase(), k);

                // Prepare records
                List<SObject> recordsToSave = new List<SObject>();
                List<Integer> sourceLineNumbers = new List<Integer>();
                List<Map<String,String>> perRowAttempt = new List<Map<String,String>>();

                // For each data line (skip header) collect attempted sets
                for (Integer rowIdx = 1; rowIdx < allLines.size(); rowIdx++) {
                    String line = allLines[rowIdx];
                    if (String.isBlank(line)) continue;
                    List<String> cols = splitCsvLine(line);

                    SObject sobj = sType.newSObject();
                    Boolean rowHasValue = false;
                    Map<String,String> attempts = new Map<String,String>();
                    attempts.put('row', String.valueOf(rowIdx+1));

                    for (String csvHeader : headerToApi.keySet()) {
                        if (!headerIndex.containsKey(csvHeader)) continue;
                        Integer colIdx = headerIndex.get(csvHeader);
                        String value = (colIdx < cols.size()) ? cols[colIdx] : null;
                        if (String.isBlank(value)) continue;

                        String requestedApi = headerToApi.get(csvHeader);
                        if (String.isBlank(requestedApi)) continue;
                        String canonicalKey = fieldsLookup.get(requestedApi.toLowerCase());
                        if (canonicalKey == null) {
                            attempts.put(requestedApi, 'SKIPPED_NO_SUCH_FIELD');
                            continue;
                        }

                        Schema.DescribeFieldResult fd = fieldsMap.get(canonicalKey).getDescribe();
                        // record the attempt
                        attempts.put(canonicalKey, value);

                        // try to convert & set
                        try {
                            Object converted = convertValueForField(value, fd);
                            if (converted != null) {
                                sobj.put(canonicalKey, converted);
                                rowHasValue = true;
                            }
                        } catch (Exception convEx) {
                            try {
                                sobj.put(canonicalKey, value);
                                rowHasValue = true;
                            } catch (Exception ignoreEx) {
                                attempts.put(canonicalKey + '_error', 'CANNOT_SET');
                            }
                        }
                    }

                    perRowAttempt.add(attempts);
                    if (rowHasValue) {
                        recordsToSave.add(sobj);
                        sourceLineNumbers.add(rowIdx+1);
                    }
                }

                res.totalRows = recordsToSave.size();

                if (recordsToSave.isEmpty()) {
                    diag.add('No records to insert after applying mappings.');
                    res.errorsJson = JSON.serialize(diag);
                    results.add(res);
                    continue;
                }

                // Insert and collect created ids
                List<String> createdIds = new List<String>();
                List<String> errorList = new List<String>();

                Database.SaveResult[] srs = Database.insert(recordsToSave, false);
                for (Integer i = 0; i < srs.size(); i++) {
                    Database.SaveResult r = srs[i];
                    Integer sourceLine = sourceLineNumbers[i];
                    if (r.isSuccess()) {
                        createdIds.add(r.getId());
                    } else {
                        for (Database.Error err : r.getErrors()) {
                            errorList.add('Line ' + sourceLine + ': ' + err.getMessage());
                        }
                    }
                }

                res.successCount = createdIds.size();
                res.failureCount = Math.max(0, res.totalRows - res.successCount);
                res.createdIdsJson = JSON.serialize(createdIds);

                // Query back actual values for comparison
                if (!createdIds.isEmpty()) {
                    // Build unique set of fields to query: include Name and all canonical keys attempted
                    Set<String> fieldsToQuery = new Set<String>{'Id','Name'};
                    for (Map<String,String> m : perRowAttempt) {
                        for (String k : m.keySet()) {
                            if (k == 'row') continue;
                            // skip "SKIPPED" markers and errors
                            if (m.get(k) == 'SKIPPED_NO_SUCH_FIELD' || k.endsWith('_error')) continue;
                            fieldsToQuery.add(k);
                        }
                    }
                    // Build SOQL
                    String fieldList = String.join(new List<String>(fieldsToQuery), ',');
                    String q = 'SELECT ' + fieldList + ' FROM ' + String.valueOf(req.sObjectApiName) + ' WHERE Id IN :createdIds';
                    List<SObject> inserted = Database.query(q);

                    Map<Id, SObject> insertedById = new Map<Id, SObject>();
                    for (SObject s : inserted) insertedById.put((Id)s.get('Id'), s);

                    // Build diagnostics per created id
                    for (Integer i = 0; i < createdIds.size(); i++) {
                        String cid = createdIds[i];
                        SObject actual = insertedById.get(cid);
                        String b = 'Created Id: ' + cid;
                        if (actual != null) {
                            for (String f : fieldsToQuery) {
                                try {
                                    Object val = actual.get(String.valueOf(f));
                                    b += ' | ' + f + '=' + String.valueOf(val);
                                } catch (Exception ex) {
                                    b += ' | ' + f + '=<err>';
                                }
                            }
                        } else {
                            b += ' | (no record found after insert)';
                        }
                        diag.add(b);
                    }
                }

                // Also add the per-row attempted mapping info
                for (Map<String,String> m : perRowAttempt) {
                    String r = 'Attempt Row ' + m.get('row') + ': ';
                    List<String> parts = new List<String>();
                    for (String k : m.keySet()) {
                        if (k == 'row') continue;
                        parts.add(k + '->' + m.get(k));
                    }
                    r += String.join(parts, ', ');
                    diag.add(r);
                }

                // add any errors
                if (!errorList.isEmpty()) diag.addAll(errorList);

            } catch (Exception ex) {
                diag.add('Unexpected error: ' + ex.getMessage());
            }

            res.errorsJson = JSON.serialize(diag);
            results.add(res);
        }

        return results;
    }

    // CSV splitter
    private static List<String> splitCsvLine(String line) {
        List<String> cols = new List<String>();
        if (line == null) return cols;
        String cur = '';
        Boolean inQuotes = false;
        Integer len = line.length();
        for (Integer i = 0; i < len; i++) {
            String c = line.substring(i, i+1);
            if (c == '"') {
                if (inQuotes && i + 1 < len && line.substring(i+1, i+2) == '"') {
                    cur += '"';
                    i++;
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
            t = t.replace('\"\"', '"');
        }
        return t;
    }

    private static Object convertValueForField(String raw, Schema.DescribeFieldResult fd) {
        if (raw == null) return null;
        String trimmed = raw.trim();
        if (trimmed == '') return null;
        Schema.DisplayType dt = fd.getType();
        try {
            if (dt == Schema.DisplayType.DATE) {
                return Date.valueOf(trimmed);
            } else if (dt == Schema.DisplayType.DATETIME) {
                return Datetime.valueOf(trimmed);
            } else if (dt == Schema.DisplayType.INTEGER) {
                return Integer.valueOf(trimmed);
            } else if (dt == Schema.DisplayType.DOUBLE || dt == Schema.DisplayType.CURRENCY || dt == Schema.DisplayType.PERCENT) {
                return Decimal.valueOf(trimmed);
            } else if (dt == Schema.DisplayType.BOOLEAN) {
                String lc = trimmed.toLowerCase();
                if (lc == 'true' || lc == '1' || lc == 'yes' || lc == 'y') return true;
                if (lc == 'false' || lc == '0' || lc == 'no' || lc == 'n') return false;
                return Boolean.valueOf(trimmed);
            } else {
                return trimmed;
            }
        } catch (Exception ex) {
            // let caller attempt a raw text set
            throw ex;
        }
    }
}