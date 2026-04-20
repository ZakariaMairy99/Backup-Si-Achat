public without sharing class PortalInvoiceScanV1Service {

    private class ScanException extends Exception {}

    // Config V1: kept in-class to avoid touching legacy config artifacts.
    private static final String GOOGLE_PROJECT_ID = '738574947169';
    private static final String GOOGLE_LOCATION = 'eu';
    private static final String GOOGLE_PROCESSOR_ID = '3f50a66f87c96999';
    private static final String GOOGLE_SERVICE_ACCOUNT_EMAIL = 'sa-docai-salesforce@si-achat-docai.iam.gserviceaccount.com';
    private static final String GOOGLE_CERTIFICATE_NAME = 'Google_DocAI_RS256';

    @AuraEnabled
    public static Map<String, Object> scanInvoiceForPortal(String base64Data, String fileExtension) {
        Map<String, Object> result = new Map<String, Object>{
            'isSuccess' => false,
            'provider' => null,
            'error' => null,
            'rawText' => '',
            'invoiceData' => defaultInvoiceData(),
            'scannedLinesData' => new List<Map<String, Object>>(),
            'warnings' => new List<String>()
        };

        if (String.isBlank(base64Data)) {
            result.put('error', 'Fichier vide.');
            return result;
        }

        String ext = String.isBlank(fileExtension) ? 'pdf' : fileExtension.toLowerCase();
        String mimeType = ext == 'pdf' ? 'application/pdf' : 'image/jpeg';

        try {
            Map<String, Object> google = scanWithGoogleDocumentAI(base64Data, mimeType);
            result.putAll(google);
            result.put('isSuccess', true);
            result.put('provider', 'google-document-ai');
            return result;
        } catch (Exception googleError) {
            String errType = googleError.getTypeName();
            String errMsg = String.isBlank(googleError.getMessage()) ? 'No details' : googleError.getMessage();
            result.put('error', 'Google Document AI indisponible [' + errType + ']: ' + errMsg);
            return result;
        }
    }

    private static Map<String, Object> defaultInvoiceData() {
        return new Map<String, Object>{
            'SupplierInvoiceNumber__c' => null,
            'DateDepot__c' => String.valueOf(Date.today()),
            'InvoiceDate__c' => null,
            'TotalAmountHT__c' => null,
            'TotalVATAmount__c' => null,
            'TotalAmountTTC__c' => null
        };
    }

    private static Map<String, Object> scanWithGoogleDocumentAI(String base64Data, String mimeType) {
        String token = getGoogleAccessToken();

        Map<String, Object> bodyMap = new Map<String, Object>{
            'rawDocument' => new Map<String, Object>{
                'content' => base64Data,
                'mimeType' => mimeType
            }
        };

        HttpRequest req = new HttpRequest();
        req.setEndpoint(
            'callout:Google_DocAI_Base_URL/v1/projects/' + GOOGLE_PROJECT_ID +
            '/locations/' + GOOGLE_LOCATION +
            '/processors/' + GOOGLE_PROCESSOR_ID + ':process'
        );
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + token);
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(bodyMap));
        req.setTimeout(120000);

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new ScanException('DOC_AI_HTTP_' + res.getStatusCode() + ': ' + truncateForLog(res.getBody(), 1000));
        }

        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        Map<String, Object> document = (Map<String, Object>) root.get('document');
        if (document == null) {
            throw new ScanException('DOC_AI_EMPTY_DOCUMENT');
        }

        Map<String, Object> invoiceData = defaultInvoiceData();
        List<Map<String, Object>> lines = new List<Map<String, Object>>();
        List<String> warnings = new List<String>();
        Integer lineIndex = 1;

        String rawText = (String) document.get('text');
        List<Object> entities = (List<Object>) document.get('entities');

        if (entities != null) {
            for (Object eObj : entities) {
                Map<String, Object> e = (Map<String, Object>) eObj;
                String typeName = normalizeType((String) e.get('type'));

                if (typeName == 'invoice_id') {
                    String invoiceNumber = getEntityText(e);
                    if (String.isNotBlank(invoiceNumber)) {
                        invoiceData.put('SupplierInvoiceNumber__c', invoiceNumber.trim());
                    }
                } else if (typeName == 'invoice_date') {
                    String invoiceDate = getEntityDateIso(e);
                    if (String.isNotBlank(invoiceDate)) {
                        invoiceData.put('InvoiceDate__c', invoiceDate);
                    }
                } else if (typeName == 'total_tax_amount' || typeName == 'tax_amount' || typeName == 'vat') {
                    Decimal vat = getEntityDecimal(e);
                    if (vat != null) {
                        invoiceData.put('TotalVATAmount__c', vat);
                    }
                } else if (typeName == 'net_amount' || typeName == 'subtotal_amount') {
                    Decimal ht = getEntityDecimal(e);
                    if (ht != null) {
                        invoiceData.put('TotalAmountHT__c', ht);
                    }
                } else if (typeName == 'total_amount') {
                    Decimal ttc = getEntityDecimal(e);
                    if (ttc != null) {
                        invoiceData.put('TotalAmountTTC__c', ttc);
                    }
                } else if (typeName == 'line_item') {
                    Map<String, Object> parsedLine = parseGoogleLineItem(e, lineIndex);
                    if (parsedLine != null) {
                        lines.add(parsedLine);
                        lineIndex++;
                    } else {
                        warnings.add('Une ligne OCR a été ignorée car incomplète.');
                    }
                }
            }
        }

        reconcileInvoiceAmounts(invoiceData, lines, rawText, warnings);

        return new Map<String, Object>{
            'rawText' => rawText,
            'invoiceData' => invoiceData,
            'scannedLinesData' => lines,
            'warnings' => warnings
        };
    }

    private static void reconcileInvoiceAmounts(
        Map<String, Object> invoiceData,
        List<Map<String, Object>> lines,
        String rawText,
        List<String> warnings
    ) {
        Decimal ht = (Decimal) invoiceData.get('TotalAmountHT__c');
        Decimal vat = (Decimal) invoiceData.get('TotalVATAmount__c');
        Decimal ttc = (Decimal) invoiceData.get('TotalAmountTTC__c');

        Decimal htFromLines = sumHtFromLines(lines);
        if (htFromLines != null && (ht == null || Math.abs(ht - htFromLines) > 0.01)) {
            ht = htFromLines.setScale(2);
            invoiceData.put('TotalAmountHT__c', ht);
            warnings.add('Montant HT harmonisé à partir des lignes scannées.');
        }

        if (ttc == null) {
            Decimal ttcFromText = extractTtcFromRawText(rawText);
            if (ttcFromText != null) {
                ttc = ttcFromText.setScale(2);
                invoiceData.put('TotalAmountTTC__c', ttc);
                warnings.add('Montant TTC déduit du texte OCR brut.');
            }
        }

        if (ht == null && ttc != null && vat != null && ttc >= vat) {
            ht = (ttc - vat).setScale(2);
            invoiceData.put('TotalAmountHT__c', ht);
            warnings.add('Montant HT recalculé via TTC - TVA.');
        }

        if (ttc == null && ht != null && vat != null) {
            ttc = (ht + vat).setScale(2);
            invoiceData.put('TotalAmountTTC__c', ttc);
            warnings.add('Montant TTC recalculé via HT + TVA.');
        }

        if (vat == null && ttc != null && ht != null && ttc >= ht) {
            vat = (ttc - ht).setScale(2);
            invoiceData.put('TotalVATAmount__c', vat);
            warnings.add('Montant TVA recalculé via TTC - HT.');
        }

        if (vat != null && ttc != null && ht != null) {
            Decimal expectedVat = (ttc - ht).setScale(2);
            if (expectedVat >= 0 && Math.abs(vat - expectedVat) > 0.01) {
                invoiceData.put('TotalVATAmount__c', expectedVat);
                warnings.add('Montant TVA corrigé pour cohérence TTC - HT.');
            }
        }
    }

    private static Decimal sumHtFromLines(List<Map<String, Object>> lines) {
        if (lines == null || lines.isEmpty()) return null;

        Decimal sum = 0;
        Integer count = 0;
        for (Map<String, Object> line : lines) {
            if (line == null) continue;
            Decimal lineHt = toDecimalFromObject(line.get('HTAmount__c'));
            if (lineHt == null) {
                Decimal qty = toDecimalFromObject(line.get('Quantity__c'));
                Decimal pu = toDecimalFromObject(line.get('UnitPriceHT__c'));
                if (qty != null && pu != null) {
                    lineHt = (qty * pu).setScale(2);
                }
            }
            if (lineHt != null) {
                sum += lineHt;
                count++;
            }
        }

        return count > 0 ? sum : null;
    }

    private static Decimal extractTtcFromRawText(String rawText) {
        if (String.isBlank(rawText)) return null;

        Matcher totalLine = Pattern.compile('(?im)^ *Total *(?:[:-])? *([0-9][0-9 .,]*) *(?:DH)? *$').matcher(rawText);
        if (totalLine.find()) {
            Decimal parsed = parseFlexibleDecimal(totalLine.group(1));
            if (parsed != null) return parsed;
        }

        Decimal lastDhAmount;
        Matcher dhValues = Pattern.compile('(?i)([0-9][0-9 .,]*) *DH').matcher(rawText);
        while (dhValues.find()) {
            Decimal parsed = parseFlexibleDecimal(dhValues.group(1));
            if (parsed != null) {
                lastDhAmount = parsed;
            }
        }
        return lastDhAmount;
    }

    private static String getGoogleAccessToken() {
        Long nowSec = DateTime.now().getTime() / 1000;
        Long expSec = nowSec + 3600;

        Map<String, Object> header = new Map<String, Object>{ 'alg' => 'RS256', 'typ' => 'JWT' };
        Map<String, Object> payload = new Map<String, Object>{
            'iss' => GOOGLE_SERVICE_ACCOUNT_EMAIL,
            'scope' => 'https://www.googleapis.com/auth/cloud-platform',
            'aud' => 'https://oauth2.googleapis.com/token',
            'iat' => nowSec,
            'exp' => expSec
        };

        String unsignedJwt =
            base64UrlEncode(Blob.valueOf(JSON.serialize(header))) + '.' +
            base64UrlEncode(Blob.valueOf(JSON.serialize(payload)));

        Blob signature;
        try {
            signature = Crypto.signWithCertificate('RSA-SHA256', Blob.valueOf(unsignedJwt), GOOGLE_CERTIFICATE_NAME);
        } catch (Exception e) {
            throw new ScanException('CERT_SIGN_FAILED(' + GOOGLE_CERTIFICATE_NAME + '): ' + safeMessage(e));
        }
        String assertion = unsignedJwt + '.' + base64UrlEncode(signature);

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Google_OAuth_Base_URL/token');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        req.setBody(
            'grant_type=' + EncodingUtil.urlEncode('urn:ietf:params:oauth:grant-type:jwt-bearer', 'UTF-8') +
            '&assertion=' + EncodingUtil.urlEncode(assertion, 'UTF-8')
        );
        req.setTimeout(120000);

        HttpResponse res;
        try {
            res = new Http().send(req);
        } catch (Exception e) {
            throw new ScanException('GOOGLE_OAUTH_CALLOUT_FAILED: ' + safeMessage(e));
        }
        if (res.getStatusCode() != 200) {
            throw new ScanException('GOOGLE_OAUTH_HTTP_' + res.getStatusCode() + ': ' + truncateForLog(res.getBody(), 1000));
        }

        Map<String, Object> tokenResp = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        String token = (String) tokenResp.get('access_token');
        if (String.isBlank(token)) {
            throw new ScanException('GOOGLE_OAUTH_EMPTY_TOKEN');
        }
        return token;
    }

    private static String safeMessage(Exception e) {
        if (e == null) return 'No exception details';
        String msg = e.getMessage();
        return String.isBlank(msg) ? 'No exception message' : msg;
    }

    private static String truncateForLog(String input, Integer maxLen) {
        if (String.isBlank(input) || maxLen == null || maxLen <= 0) return input;
        return input.length() > maxLen ? input.substring(0, maxLen) + '...[truncated]' : input;
    }

    private static Map<String, Object> parseGoogleLineItem(Map<String, Object> lineEntity, Integer lineIndex) {
        List<Object> props = (List<Object>) lineEntity.get('properties');
        if (props == null || props.isEmpty()) return null;

        String productName;
        Decimal quantity;
        Decimal unitPrice;
        Decimal htAmount;

        for (Object propObj : props) {
            Map<String, Object> prop = (Map<String, Object>) propObj;
            String t = normalizeType((String) prop.get('type'));

            if (t == 'description' || t == 'item' || t == 'line_item/description') {
                productName = getEntityText(prop);
            } else if (t == 'quantity' || t == 'line_item/quantity') {
                quantity = getEntityDecimal(prop);
            } else if (t == 'unit_price' || t == 'line_item/unit_price') {
                unitPrice = getEntityDecimal(prop);
            } else if (t == 'amount' || t == 'line_item/amount') {
                htAmount = getEntityDecimal(prop);
            }
        }

        if (String.isBlank(productName) || quantity == null || unitPrice == null || htAmount == null) {
            return null;
        }

        return new Map<String, Object>{
            'Id' => 'SCAN_' + lineIndex,
            'ProductName__c' => productName,
            'Quantity__c' => quantity,
            'UnitPriceHT__c' => unitPrice,
            'HTAmount__c' => htAmount
        };
    }

    private static String getEntityText(Map<String, Object> entity) {
        if (entity == null) return null;

        String mentionText = (String) entity.get('mentionText');
        if (String.isNotBlank(mentionText)) return mentionText;

        Map<String, Object> normalizedValue = (Map<String, Object>) entity.get('normalizedValue');
        if (normalizedValue != null) {
            String text = (String) normalizedValue.get('text');
            if (String.isNotBlank(text)) return text;
        }

        return null;
    }

    private static Decimal getEntityDecimal(Map<String, Object> entity) {
        if (entity == null) return null;

        Map<String, Object> normalizedValue = (Map<String, Object>) entity.get('normalizedValue');
        if (normalizedValue != null) {
            if (normalizedValue.containsKey('moneyValue')) {
                Map<String, Object> money = (Map<String, Object>) normalizedValue.get('moneyValue');
                if (money != null) {
                    if (money.containsKey('units') || money.containsKey('nanos')) {
                        Decimal units = toDecimalFromObject(money.get('units'));
                        Decimal nanos = toDecimalFromObject(money.get('nanos'));
                        Decimal base = units != null ? units : 0;
                        if (nanos != null) {
                            base += (nanos / 1000000000);
                        }
                        return base;
                    }
                }
            }

            String text = (String) normalizedValue.get('text');
            Decimal parsedText = parseFlexibleDecimal(text);
            if (parsedText != null) return parsedText;
        }

        return parseFlexibleDecimal((String) entity.get('mentionText'));
    }

    private static String getEntityDateIso(Map<String, Object> entity) {
        if (entity == null) return null;

        Map<String, Object> normalizedValue = (Map<String, Object>) entity.get('normalizedValue');
        if (normalizedValue != null && normalizedValue.containsKey('dateValue')) {
            Map<String, Object> dateValue = (Map<String, Object>) normalizedValue.get('dateValue');
            if (dateValue != null) {
                Integer y = toIntegerFromObject(dateValue.get('year'));
                Integer m = toIntegerFromObject(dateValue.get('month'));
                Integer d = toIntegerFromObject(dateValue.get('day'));
                if (y != null && m != null && d != null) {
                    try {
                        return String.valueOf(Date.newInstance(y, m, d));
                    } catch (Exception ex) {
                        // fallback to text below
                    }
                }
            }
        }

        return toIsoDate(getEntityText(entity));
    }

    private static Decimal parseFlexibleDecimal(String rawAmount) {
        if (String.isBlank(rawAmount)) return null;
        String cleaned = rawAmount.replaceAll('[^0-9,\\.]', '');
        if (String.isBlank(cleaned)) return null;

        Integer lastComma = cleaned.lastIndexOf(',');
        Integer lastDot = cleaned.lastIndexOf('.');

        if (lastComma >= 0 && lastDot >= 0) {
            if (lastComma > lastDot) {
                cleaned = cleaned.replace('.', '');
                cleaned = cleaned.replace(',', '.');
            } else {
                cleaned = cleaned.replace(',', '');
            }
        } else if (lastComma >= 0) {
            cleaned = cleaned.replace('.', '');
            cleaned = cleaned.replace(',', '.');
        } else {
            Integer dotCount = cleaned.length() - cleaned.replace('.', '').length();
            if (dotCount > 1) cleaned = cleaned.replace('.', '');
        }

        try {
            return Decimal.valueOf(cleaned);
        } catch (Exception ex) {
            return null;
        }
    }

    private static String toIsoDate(String rawDate) {
        if (String.isBlank(rawDate)) return null;
        String normalized = rawDate.replace('-', '/').replace('.', '/');
        List<String> parts = normalized.split('/');
        if (parts.size() != 3) return null;

        String day = parts[0].trim();
        String month = parts[1].trim();
        String year = parts[2].trim();

        if (day.length() == 1) day = '0' + day;
        if (month.length() == 1) month = '0' + month;
        if (year.length() == 2) year = '20' + year;

        if (day.length() != 2 || month.length() != 2 || year.length() != 4) return null;
        return year + '-' + month + '-' + day;
    }

    private static Integer toIntegerFromObject(Object value) {
        if (value == null) return null;
        try {
            if (value instanceof Integer) return (Integer) value;
            if (value instanceof Long) return Integer.valueOf(String.valueOf((Long) value));
            if (value instanceof Decimal) return Integer.valueOf(String.valueOf(((Decimal) value).intValue()));
            if (value instanceof Double) return Integer.valueOf(String.valueOf(((Double) value).intValue()));
            return Integer.valueOf(String.valueOf(value));
        } catch (Exception e) {
            return null;
        }
    }

    private static Decimal toDecimalFromObject(Object value) {
        if (value == null) return null;
        try {
            if (value instanceof Decimal) return (Decimal) value;
            if (value instanceof Integer) return Decimal.valueOf(String.valueOf((Integer) value));
            if (value instanceof Long) return Decimal.valueOf(String.valueOf((Long) value));
            if (value instanceof Double) return Decimal.valueOf(String.valueOf((Double) value));
            String raw = String.valueOf(value);
            if (String.isBlank(raw)) return null;
            String normalized = raw.replaceAll(' +', '').replace(',', '.');
            return Decimal.valueOf(normalized);
        } catch (Exception ex) {
            return null;
        }
    }

    private static String normalizeType(String typeName) {
        return String.isBlank(typeName) ? '' : typeName.trim().toLowerCase();
    }

    private static String base64UrlEncode(Blob data) {
        String b64 = EncodingUtil.base64Encode(data);
        b64 = b64.replace('+', '-').replace('/', '_').replace('=', '');
        return b64;
    }
}