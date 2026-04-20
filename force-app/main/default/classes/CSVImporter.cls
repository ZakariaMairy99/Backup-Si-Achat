/**
 * CSVImporter
 *
 * Invocable Apex to import CSV rows into an sObject using a mapping from CSV header -> sObject field API name.
 *
 * Inputs (via ImportRequest):
 * - csvText: decoded CSV content (first line = header)
 * - mappingJson: JSON array: [{"csvHeader":"Header Name","targetApi":"Field__c"}, ...]
 * - sObjectApiName: target sObject API name, e.g. "Budget__c"
 * - upsertExternalIdField: (optional) API name of an external id field to upsert by (e.g. "External_Id__c")
 *
 * Output (ImportResult):
 * - totalRows, successCount, failureCount, createdIdsJson, errorsJson
 *
 * Notes / Limitations:
 * - Date/time parsing is basic; adjust for custom formats if needed.
 * - Reference lookups are not performed (if a value is not an Id, no automatic lookup).
 * - For very large files, consider a Queueable/Batchable approach.
 */
public with sharing class CSVImporter {

    @InvocableMethod(label='Import CSV to SObject (Mapping JSON)')
    public static List<ImportResult> importCsv(List<ImportRequest> requests) {
        List<ImportResult> results = new List<ImportResult>();
        if (requests == null || requests.isEmpty()) return results;

        for (ImportRequest req : requests) {
            ImportResult res = new ImportResult();
            // initialize defaults
            res.totalRows = 0;
            res.successCount = 0;
            res.failureCount = 0;
            res.createdIdsJson = '[]';
            res.errorsJson = '[]';
            res.successRowsJson = '[]';
            res.failedRowsJson = '[]';
            res.headersJson = '[]';

            try {
                if (String.isBlank(req.csvText) || String.isBlank(req.mappingJson) || String.isBlank(req.sObjectApiName)) {
                    res.errorsJson = JSON.serialize(new List<String>{'Missing required input (csvText, mappingJson or sObjectApiName)'});
                    res.successRowsJson = '[]';
                    res.failedRowsJson = '[]';
                    results.add(res);
                    continue;
                }

                // Normalize newlines to '\n' and strip BOM/leading whitespace
                String normalized = req.csvText.replace('\r\n', '\n').replace('\r', '\n');
                // Remove UTF-8 BOM if present and trim surrounding whitespace
                normalized = normalized.replace('\uFEFF', '');
                normalized = normalized.trim();

                // Split lines and trim leading/trailing blank lines
                List<String> allLines = normalized.split('\n');
                while (!allLines.isEmpty() && String.isBlank(allLines[0])) allLines.remove(0);
                while (!allLines.isEmpty() && String.isBlank(allLines[allLines.size()-1])) allLines.remove(allLines.size()-1);

                if (allLines.isEmpty()) {
                    // nothing to import
                    results.add(res);
                    continue;
                }

                // Parse header line (also ensure header doesn't contain BOM or stray whitespace)
                String headerLine = allLines[0] == null ? '' : allLines[0].replace('\uFEFF', '').trim();
                List<String> headers = splitCsvLine(headerLine);
                // expose headers for export
                res.headersJson = JSON.serialize(headers);

                // Parse mappingJson into Map<header, apiName>
                Map<String, String> headerToApi = new Map<String, String>();
                try {
                    Object parsed = JSON.deserializeUntyped(req.mappingJson);
                    if (parsed instanceof List<Object>) {
                        for (Object o : (List<Object>) parsed) {
                            if (o instanceof Map<String, Object>) {
                                Map<String, Object> m = (Map<String, Object>) o;
                                String csvHeader = (m.containsKey('csvHeader') && m.get('csvHeader') != null) ? String.valueOf(m.get('csvHeader')) : null;
                                String apiName = (m.containsKey('targetApi') && m.get('targetApi') != null) ? String.valueOf(m.get('targetApi')) : null;
                                if (!String.isBlank(csvHeader) && !String.isBlank(apiName)) {
                                    headerToApi.put(csvHeader, apiName);
                                }
                            }
                        }
                    }
                } catch (Exception ex) {
                    res.errorsJson = JSON.serialize(new List<String>{'Invalid mappingJson: ' + ex.getMessage()});
                    res.successRowsJson = '[]';
                    res.failedRowsJson = '[]';
                    results.add(res);
                    continue;
                }

                if (headerToApi.isEmpty()) {
                    res.errorsJson = JSON.serialize(new List<String>{'No mappings provided'});
                    res.successRowsJson = '[]';
                    res.failedRowsJson = '[]';
                    results.add(res);
                    continue;
                }

                // Build header -> index map
                Map<String, Integer> headerIndex = new Map<String, Integer>();
                for (Integer i = 0; i < headers.size(); i++) {
                    headerIndex.put(headers[i], i);
                }

                // Describe sObject and fields
                Schema.SObjectType sType = Schema.getGlobalDescribe().get(req.sObjectApiName);
                if (sType == null) {
                    res.errorsJson = JSON.serialize(new List<String>{'Unknown sObject: ' + req.sObjectApiName});
                    res.successRowsJson = '[]';
                    res.failedRowsJson = '[]';
                    results.add(res);
                    continue;
                }
                Map<String, Schema.SObjectField> fieldsMap = sType.getDescribe().fields.getMap();

                // Prepare list of sObjects to insert/upsert
                List<SObject> recordsToSave = new List<SObject>();
                List<Integer> sourceLineNumbers = new List<Integer>();
                List<Map<String, Object>> sourceRowDataList = new List<Map<String, Object>>();
                List<String> sourceRawLines = new List<String>();

                // Process each data line (skip header)
                Integer totalRows = Math.max(0, allLines.size() - 1);
                res.totalRows = totalRows;
                for (Integer rowIdx = 1; rowIdx < allLines.size(); rowIdx++) {
                    String line = allLines[rowIdx];
                    if (String.isBlank(line)) {
                        // skip blank lines; they do reduce total rows count
                        continue;
                    }
                    List<String> cols = splitCsvLine(line);

                    SObject sobj = sType.newSObject(); // create new sObject instance
                    Boolean rowHasValue = false;

                    // For each mapping, set sObject field if present
                    for (String csvHeader : headerToApi.keySet()) {
                        if (!headerIndex.containsKey(csvHeader)) continue;
                        Integer colIdx = headerIndex.get(csvHeader);
                        String value = (colIdx < cols.size()) ? cols[colIdx] : null;
                        if (String.isBlank(value)) continue;
                        String fieldApi = headerToApi.get(csvHeader);
                        if (!fieldsMap.containsKey(fieldApi)) {
                            // field not found, skip setting it
                            continue;
                        }
                        Schema.DescribeFieldResult fd = fieldsMap.get(fieldApi).getDescribe();
                        try {
                            Object converted = convertValueForField(value, fd);
                            // Only set non-null converted values
                            if (converted != null) {
                                sobj.put(fieldApi, converted);
                                rowHasValue = true;
                            }
                        } catch (Exception convEx) {
                            // if conversion fails, attempt to set raw string where possible
                            try {
                                sobj.put(fieldApi, value);
                                rowHasValue = true;
                            } catch (Exception ignoreEx) {
                                // cannot set the field; record as later error if needed
                            }
                        }
                    }

                    // Apply screen field overrides (these take precedence over CSV values)
                    if (!String.isBlank(req.screenFieldsJson)) {
                        Map<String, Object> screenFields = parseScreenFields(req.screenFieldsJson);
                        if (!screenFields.isEmpty()) {
                            for (String fieldApi : screenFields.keySet()) {
                                if (!fieldsMap.containsKey(fieldApi)) continue;
                                Object value = screenFields.get(fieldApi);
                                if (value != null) {
                                    Schema.DescribeFieldResult fd = fieldsMap.get(fieldApi).getDescribe();
                                    try {
                                        Object converted = convertValueForField(String.valueOf(value), fd);
                                        if (converted != null) {
                                            sobj.put(fieldApi, converted);
                                            rowHasValue = true;
                                        }
                                    } catch (Exception convEx) {
                                        try {
                                            sobj.put(fieldApi, value);
                                            rowHasValue = true;
                                        } catch (Exception ignoreEx) {
                                            // cannot set the field
                                        }
                                    }
                                }
                            }
                        }
                    }

                    if (rowHasValue) {
                        // capture original row data (header -> value) and raw line for export/debug
                        Map<String, Object> rowDataMap = new Map<String, Object>();
                        for (Integer hi = 0; hi < headers.size(); hi++) {
                            String h = headers[hi];
                            String v = (hi < cols.size()) ? cols[hi] : null;
                            rowDataMap.put(h, v);
                        }
                        recordsToSave.add(sobj);
                        sourceLineNumbers.add(rowIdx + 1); // human-readable line number (1-based)
                        sourceRowDataList.add(rowDataMap);
                        sourceRawLines.add(line);
                    }
                }

                // If nothing to save
                if (recordsToSave.isEmpty()) {
                    res.successCount = 0;
                    res.failureCount = 0;
                    res.createdIdsJson = '[]';
                    res.errorsJson = '[]';
                    res.successRowsJson = '[]';
                    res.failedRowsJson = '[]';
                    results.add(res);
                    continue;
                }

                // Perform DML (upsert if external id provided)
                List<String> createdIds = new List<String>();
                List<String> errorList = new List<String>();
                List<Map<String, Object>> successRows = new List<Map<String, Object>>();
                List<Map<String, Object>> failedRows = new List<Map<String, Object>>();

                if (!String.isBlank(req.upsertExternalIdField)) {
                    try {
                        // Fallback upsert implementation: perform lookup by external id per record,
                        List<SObject> toInsert = new List<SObject>();
                        List<Integer> toInsertLines = new List<Integer>();
                        List<SObject> toUpdate = new List<SObject>();
                        List<Integer> toUpdateLines = new List<Integer>();

                        for (Integer i = 0; i < recordsToSave.size(); i++) {
                            SObject r = recordsToSave[i];
                            Integer srcLine = sourceLineNumbers[i];
                            Object extVal = null;
                            try {
                                extVal = r.get(req.upsertExternalIdField);
                            } catch (Exception e) {
                                extVal = null;
                            }
                            String extStr = (extVal == null) ? null : String.valueOf(extVal);
                            if (!String.isBlank(extStr)) {
                                // dynamic query to find existing record by external id
                                String q = 'SELECT Id FROM ' + String.valueOf(req.sObjectApiName) + ' WHERE ' + String.valueOf(req.upsertExternalIdField) + ' = \'' + String.escapeSingleQuotes(extStr) + '\' LIMIT 1';
                                try {
                                    List<SObject> found = Database.query(q);
                                    if (!found.isEmpty()) {
                                        // set Id to update
                                        r.put('Id', found[0].get('Id'));
                                        toUpdate.add(r);
                                        toUpdateLines.add(srcLine);
                                    } else {
                                        toInsert.add(r);
                                        toInsertLines.add(srcLine);
                                    }
                                } catch (Exception qEx) {
                                    // on query error, fall back to insert
                                    toInsert.add(r);
                                    toInsertLines.add(srcLine);
                                }
                            } else {
                                toInsert.add(r);
                                toInsertLines.add(srcLine);
                            }
                        }

                        // perform inserts
                        if (!toInsert.isEmpty()) {
                            Database.SaveResult[] insRes = Database.insert(toInsert, false);
                            for (Integer i = 0; i < insRes.size(); i++) {
                                Database.SaveResult sr = insRes[i];
                                Integer srcLine = toInsertLines[i];
                                if (sr.isSuccess()) {
                                    createdIds.add(sr.getId());
                                    Map<String, Object> rowDetail = new Map<String, Object>();
                                    rowDetail.put('lineNumber', srcLine);
                                    rowDetail.put('recordId', sr.getId());
                                    rowDetail.put('status', 'inserted');
                                    successRows.add(rowDetail);
                                } else {
                                    List<String> rowErrors = new List<String>();
                                    for (Database.Error err : sr.getErrors()) {
                                        String errMsg = err.getMessage();
                                        errorList.add('Line ' + srcLine + ': ' + errMsg);
                                        rowErrors.add(errMsg);
                                    }
                                    Map<String, Object> rowDetail = new Map<String, Object>();
                                    rowDetail.put('lineNumber', srcLine);
                                    rowDetail.put('errors', rowErrors);
                                    rowDetail.put('status', 'failed');
                                    // include original CSV row data and raw line for export/debug
                                    Integer srcIdx = toInsertLines[i] != null ? toInsertLines[i] : null;
                                    // find matching index in sourceLineNumbers if possible
                                    Integer dataIndex = null;
                                    for (Integer k = 0; k < sourceLineNumbers.size(); k++) {
                                        if (sourceLineNumbers[k] == srcLine) { dataIndex = k; break; }
                                    }
                                    if (dataIndex != null && dataIndex >= 0 && dataIndex < sourceRowDataList.size()) {
                                        rowDetail.put('rowData', sourceRowDataList[dataIndex]);
                                        rowDetail.put('rawLine', sourceRawLines[dataIndex]);
                                    }
                                    failedRows.add(rowDetail);
                                }
                            }
                        }

                        // perform updates
                        if (!toUpdate.isEmpty()) {
                            Database.SaveResult[] updRes = Database.update(toUpdate, false);
                            for (Integer i = 0; i < updRes.size(); i++) {
                                Database.SaveResult sr = updRes[i];
                                Integer srcLine = toUpdateLines[i];
                                if (sr.isSuccess()) {
                                    createdIds.add(sr.getId());
                                    Map<String, Object> rowDetail = new Map<String, Object>();
                                    rowDetail.put('lineNumber', srcLine);
                                    rowDetail.put('recordId', sr.getId());
                                    rowDetail.put('status', 'updated');
                                    successRows.add(rowDetail);
                                } else {
                                    List<String> rowErrors = new List<String>();
                                    for (Database.Error err : sr.getErrors()) {
                                        String errMsg = err.getMessage();
                                        errorList.add('Line ' + srcLine + ': ' + errMsg);
                                        rowErrors.add(errMsg);
                                    }
                                    Map<String, Object> rowDetail = new Map<String, Object>();
                                    rowDetail.put('lineNumber', srcLine);
                                    rowDetail.put('errors', rowErrors);
                                    rowDetail.put('status', 'failed');
                                    Integer dataIndex = null;
                                    for (Integer k = 0; k < sourceLineNumbers.size(); k++) {
                                        if (sourceLineNumbers[k] == srcLine) { dataIndex = k; break; }
                                    }
                                    if (dataIndex != null && dataIndex >= 0 && dataIndex < sourceRowDataList.size()) {
                                        rowDetail.put('rowData', sourceRowDataList[dataIndex]);
                                        rowDetail.put('rawLine', sourceRawLines[dataIndex]);
                                    }
                                    failedRows.add(rowDetail);
                                }
                            }
                        }
                    } catch (Exception dmlEx) {
                        errorList.add('DML upsert fallback failed: ' + dmlEx.getMessage());
                    }
                } else {
                    try {
                        Database.SaveResult[] srs = Database.insert(recordsToSave, false);
                        for (Integer i = 0; i < srs.size(); i++) {
                            Database.SaveResult r = srs[i];
                            Integer sourceLine = sourceLineNumbers[i];
                            if (r.isSuccess()) {
                                createdIds.add(r.getId());
                                Map<String, Object> rowDetail = new Map<String, Object>();
                                rowDetail.put('lineNumber', sourceLine);
                                rowDetail.put('recordId', r.getId());
                                rowDetail.put('status', 'inserted');
                                successRows.add(rowDetail);
                            } else {
                                List<String> rowErrors = new List<String>();
                                for (Database.Error err : r.getErrors()) {
                                    String errMsg = err.getMessage();
                                    errorList.add('Line ' + sourceLine + ': ' + errMsg);
                                    rowErrors.add(errMsg);
                                }
                                Map<String, Object> rowDetail = new Map<String, Object>();
                                rowDetail.put('lineNumber', sourceLine);
                                rowDetail.put('errors', rowErrors);
                                rowDetail.put('status', 'failed');
                                // attach original rowData/rawLine using the index from source lists
                                Integer dataIndex = i;
                                if (dataIndex != null && dataIndex >= 0 && dataIndex < sourceRowDataList.size()) {
                                    rowDetail.put('rowData', sourceRowDataList[dataIndex]);
                                    rowDetail.put('rawLine', sourceRawLines[dataIndex]);
                                }
                                failedRows.add(rowDetail);
                            }
                        }
                    } catch (Exception dmlEx) {
                        errorList.add('DML insert failed: ' + dmlEx.getMessage());
                    }
                }

                res.successCount = createdIds.size();
                // failureCount = totalRows - successCount (reflects skipped or failed rows)
                res.failureCount = Math.max(0, res.totalRows - res.successCount);
                res.createdIdsJson = JSON.serialize(createdIds);
                res.errorsJson = JSON.serialize(errorList);
                res.successRowsJson = JSON.serialize(successRows);
                res.failedRowsJson = JSON.serialize(failedRows);

            } catch (Exception ex) {
                res.errorsJson = JSON.serialize(new List<String>{'Unexpected error: ' + ex.getMessage()});
            }

            results.add(res);
        }

        return results;
    }

    // Helper: split a CSV line into columns, handling quoted fields and doubled quotes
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
            t = t.replace('\"\"', '"');
        }
        return t;
    }

    // Convert CSV string value to appropriate Apex type based on field describe
    private static Object convertValueForField(String raw, Schema.DescribeFieldResult fd) {
        if (raw == null) return null;
        String trimmed = raw.trim();
        if (trimmed == '') return null;
        Schema.DisplayType dt = fd.getType();

        try {
            if (dt == Schema.DisplayType.DATE) {
                // Try Date.valueOf (expects yyyy-MM-dd)
                try {
                    return Date.valueOf(trimmed);
                } catch (Exception ex) {
                    // try common mm/dd/yyyy
                    List<String> parts = trimmed.split('/');
                    if (parts.size() == 3) {
                        Integer m = Integer.valueOf(parts[0]);
                        Integer d = Integer.valueOf(parts[1]);
                        Integer y = Integer.valueOf(parts[2]);
                        return Date.newInstance(y, m, d);
                    }
                    // fallback: try parsing yyyy/MM/dd
                    parts = trimmed.split('/');
                    throw ex;
                }
            } else if (dt == Schema.DisplayType.DATETIME) {
                try {
                    return Datetime.valueOf(trimmed);
                } catch (Exception ex) {
                    // If only date is present, create a datetime at midnight
                    try {
                        Date d = Date.valueOf(trimmed);
                        return Datetime.newInstance(d, Time.newInstance(0,0,0,0));
                    } catch (Exception e2) {
                        throw ex;
                    }
                }
            } else if (dt == Schema.DisplayType.INTEGER) {
                return Integer.valueOf(trimmed);
            } else if (dt == Schema.DisplayType.DOUBLE || dt == Schema.DisplayType.CURRENCY || dt == Schema.DisplayType.PERCENT || dt == Schema.DisplayType.DOUBLE) {
                return Decimal.valueOf(trimmed);
            } else if (dt == Schema.DisplayType.BOOLEAN) {
                String lc = trimmed.toLowerCase();
                if (lc == 'true' || lc == '1' || lc == 'yes' || lc == 'y') return true;
                if (lc == 'false' || lc == '0' || lc == 'no' || lc == 'n') return false;
                // fallback: try Boolean.valueOf (may throw)
                return Boolean.valueOf(trimmed);
            } else if (dt == Schema.DisplayType.PICKLIST || dt == Schema.DisplayType.STRING || dt == Schema.DisplayType.ID || dt == Schema.DisplayType.MULTIPICKLIST || dt == Schema.DisplayType.TEXTAREA || dt == Schema.DisplayType.URL || dt == Schema.DisplayType.EMAIL || dt == Schema.DisplayType.PHONE) {
                return trimmed;
            } else if (dt == Schema.DisplayType.REFERENCE) {
                // if looks like an Id (15/18 char), set it; otherwise leave as string (no lookup)
                if (trimmed.length() == 15 || trimmed.length() == 18) return trimmed;
                return trimmed;
            } else {
                // default: return trimmed string
                return trimmed;
            }
        } catch (Exception ex) {
            // bubble up conversion exception to caller
            throw ex;
        }
    }

    private static String escapeForJson(String s) {
        if (s == null) return '';
        s = s.replace('\\', '\\\\');
        s = s.replace('"', '\\"');
        s = s.replace('\n', '\\n');
        s = s.replace('\r', '\\r');
        return s;
    }

    // Parse screen fields JSON into Map<fieldApi, value>
    // Expected format: {"Field__c": "value", "AnotherField__c": "anotherValue"}
    private static Map<String, Object> parseScreenFields(String screenFieldsJson) {
        Map<String, Object> result = new Map<String, Object>();
        if (String.isBlank(screenFieldsJson)) return result;
        
        try {
            Object parsed = JSON.deserializeUntyped(screenFieldsJson);
            if (parsed instanceof Map<String, Object>) {
                result = (Map<String, Object>) parsed;
            }
        } catch (Exception ex) {
            // If parsing fails, return empty map
            System.debug('Failed to parse screenFieldsJson: ' + ex.getMessage());
        }
        
        return result;
    }

    // Invocable input wrapper
    public class ImportRequest {
        @InvocableVariable(label='CSV Text (decoded)') public String csvText;
        @InvocableVariable(label='Mapping JSON') public String mappingJson;
        @InvocableVariable(label='Target sObject API Name') public String sObjectApiName;
        @InvocableVariable(label='Upsert External Id Field (optional)') public String upsertExternalIdField;
        @InvocableVariable(label='Screen Field Overrides JSON (optional)') public String screenFieldsJson;
    }

    // Invocable output wrapper
    public class ImportResult {
        @InvocableVariable(label='Total Rows in CSV') public Integer totalRows;
        @InvocableVariable(label='Success Count') public Integer successCount;
        @InvocableVariable(label='Failure Count') public Integer failureCount;
        @InvocableVariable(label='Created/Upserted Record Ids (JSON array)') public String createdIdsJson;
        @InvocableVariable(label='Errors (JSON array of strings)') public String errorsJson;
        @InvocableVariable(label='Successful Rows Details (JSON)') public String successRowsJson;
            @InvocableVariable(label='Failed Rows Details (JSON)') public String failedRowsJson;
            @InvocableVariable(label='CSV Headers (JSON array)') public String headersJson;
    }
}