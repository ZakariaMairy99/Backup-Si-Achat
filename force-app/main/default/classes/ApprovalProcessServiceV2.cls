/**
 * @description V2 Approval Process Service - metadata-driven and extensible.
 */
public without sharing class ApprovalProcessServiceV2 {
    private static final String APPROVAL_FIELD = 'TECH_ApprovalProcessSteps__c';

    public interface ApprovalEvaluator {
        WR001_GetApprovalMatrixV2 evaluate(EvaluationContext ctx);
    }

    public class DefaultApprovalEvaluator implements ApprovalEvaluator {
        public WR001_GetApprovalMatrixV2 evaluate(EvaluationContext ctx) {
            WR001_GetApprovalMatrixV2 approvalMatrix = new WR001_GetApprovalMatrixV2();
            List<WR001_GetApprovalMatrixV2.Step> steps = new List<WR001_GetApprovalMatrixV2.Step>();

            List<ApprovalMatrixParameter__c> matrixParams;
            if (String.isNotBlank(ctx.recordTypeName)) {
                matrixParams = EM014_ApprovalMatrixParameter.getListByObjectAndCountryAndRecordType(
                    ctx.sObjectName,
                    ctx.country,
                    ctx.recordTypeName
                );
            }
            if (matrixParams == null || matrixParams.isEmpty()) {
                matrixParams = EM014_ApprovalMatrixParameter.getListByObjectAndCountry(ctx.sObjectName, ctx.country);
            }

            List<Approval_Matrix_Order__mdt> approvalOrder;
            if (String.isNotBlank(ctx.recordTypeName)) {
                approvalOrder = EM027_ApprovalMatrixOrderMdt.getListByObjectAndRecordType(
                    ctx.sObjectName,
                    ctx.recordTypeName,
                    ctx.country
                );
            }
            if (approvalOrder == null || approvalOrder.isEmpty()) {
                approvalOrder = EM027_ApprovalMatrixOrderMdt.getListByObject(ctx.sObjectName, ctx.country);
            }

            List<ApprovalMatrixParameter__c> validParams = new List<ApprovalMatrixParameter__c>();
            Set<Id> seenParams = new Set<Id>();

            for (Approval_Matrix_Order__mdt ord : approvalOrder) {
                for (ApprovalMatrixParameter__c param : matrixParams) {
                    if (param.Role__c != ord.MasterLabel) {
                        continue;
                    }

                    Decimal currentAmount = (ctx.ttc == null) ? 0 : ctx.ttc;
                    Decimal minAmount = (param.MinAmount__c == null) ? 0 : param.MinAmount__c;
                    Boolean amountValid = minAmount <= currentAmount &&
                        (param.MaxAmount__c == null || param.MaxAmount__c >= currentAmount);

                    Boolean costCenterValid = true;
                    if (String.isNotBlank(param.CostCenterCode__c)) {
                        costCenterValid = ctx.costCenterSet != null && ctx.costCenterSet.contains(param.CostCenterCode__c);
                    }

                    Boolean familyValid = true;
                    if (String.isNotBlank(param.PurchaseFamilyCode__c)) {
                        familyValid = ctx.mapCostCenterByFamily != null &&
                            ctx.mapCostCenterByFamily.containsKey(param.PurchaseFamilyCode__c);
                    }

                    if (amountValid && costCenterValid && familyValid && !seenParams.contains(param.Id)) {
                        validParams.add(param);
                        seenParams.add(param.Id);
                    }
                }
            }

            Set<String> groupNames = new Set<String>();
            for (ApprovalMatrixParameter__c p : validParams) {
                if (String.isNotBlank(p.Group__c)) {
                    groupNames.add(p.Group__c);
                }
                if (String.isNotBlank(p.DelegatedGroup__c)) {
                    groupNames.add(p.DelegatedGroup__c);
                }
            }

            Map<String, Group> mapGroupByName = new Map<String, Group>();
            if (!groupNames.isEmpty()) {
                for (Group g : [SELECT Id, DeveloperName FROM Group WHERE DeveloperName IN :groupNames]) {
                    mapGroupByName.put(g.DeveloperName, g);
                }
            }

            Integer count = 0;
            Set<String> addedApprovers = new Set<String>();
            for (ApprovalMatrixParameter__c param : validParams) {
                WR001_GetApprovalMatrixV2.Step step = new WR001_GetApprovalMatrixV2.Step();
                step.orderStep = ++count;
                step.role = param.Role__c;
                step.IsObservator = param.IsObservator__c;
                step.createTask = true;

                if (String.isNotBlank(param.Group__c) && mapGroupByName.containsKey(param.Group__c)) {
                    step.isUser = false;
                    step.ApprovalName = param.Group__c;
                    step.ApprovalID = String.valueOf(mapGroupByName.get(param.Group__c).Id);
                } else if (param.Approval__c != null) {
                    step.isUser = true;
                    step.ApprovalName = param.Approval__r.Name;
                    step.ApprovalID = String.valueOf(param.Approval__c);

                    if (param.DelegatedUser__c != null) {
                        step.delegatedApprovalName = param.DelegatedUser__r.Name;
                        step.delegatedApprovalId = String.valueOf(param.DelegatedUser__c);
                        step.delegatedIsUser = true;
                    } else if (
                        String.isNotBlank(param.DelegatedGroup__c) &&
                        mapGroupByName.containsKey(param.DelegatedGroup__c)
                    ) {
                        step.delegatedApprovalName = param.DelegatedGroup__c;
                        step.delegatedApprovalId = String.valueOf(mapGroupByName.get(param.DelegatedGroup__c).Id);
                        step.delegatedIsUser = false;
                    }
                }

                if (String.isNotBlank(step.ApprovalID) && !addedApprovers.contains(step.ApprovalID)) {
                    addedApprovers.add(step.ApprovalID);
                    steps.add(step);
                }
            }

            approvalMatrix.steps = steps;
            return approvalMatrix;
        }
    }

    public class EvaluationContext {
        public String sObjectName;
        public Decimal ttc;
        public Set<String> costCenterSet;
        public Integer deliveryDays;
        public String recordTypeName;
        public String country;
        public Map<String, Set<String>> mapCostCenterByFamily;
        public Approval_Object_Config__mdt config;
        public SObject parentRecord;
        public Id recordId;
    }

    /**
     * @description Calculates initial steps by dynamically reading metadata config.
     */
    public static void setDefaultApprovalProcessSteps(Id recordId) {
        if (recordId == null) {
            throw new CustomException('recordId is required.');
        }

        String sObjectName = recordId.getSObjectType().getDescribe().getName();
        Approval_Object_Config__mdt config = getObjectConfig(sObjectName);
        if (config == null) {
            throw new CustomException('Approval configuration missing for ' + sObjectName + '.');
        }

        validateConfig(config);
        validateFieldPath(config.SObject_API_Name__c, config.Amount_Field_API_Name__c);
        validateFieldPath(config.SObject_API_Name__c, config.Country_Field_API_Name__c);
        validateFieldPath(config.SObject_API_Name__c, config.RecordType_DevName_Field__c);

        String parentQuery = buildParentQuery(config);
        SObject parentRecord = Database.query(parentQuery + ' WHERE Id = :recordId LIMIT 1');
        if (parentRecord == null) {
            throw new CustomException('Record not found for id ' + recordId + '.');
        }

        Decimal ttc = extractDecimal(parentRecord, config.Amount_Field_API_Name__c);
        String country = extractString(parentRecord, config.Country_Field_API_Name__c);
        String recordTypeName = extractString(parentRecord, config.RecordType_DevName_Field__c);

        if (
            String.isNotBlank(config.Bypass_Record_Types__c) &&
            isBypassedRecordType(config.Bypass_Record_Types__c, recordTypeName)
        ) {
            ttc = 0;
        }

        Set<String> costCenterSet = new Set<String>();
        Map<String, Set<String>> mapCostCenterByFamily = new Map<String, Set<String>>();

        if (config.Has_Child_Lines__c && ttc != 0) {
            validateConfigChildFields(config);
            String childQuery = buildChildQuery(config);
            List<SObject> childLines = Database.query(childQuery + ' WHERE ' + config.Child_Lookup_To_Parent__c + ' = :recordId');

            for (SObject line : childLines) {
                String costCenter = extractString(line, config.Child_Cost_Center_Field__c);
                String familyCode = extractString(line, config.Child_Family_Code_Field__c);

                if (String.isNotBlank(costCenter)) {
                    costCenterSet.add(costCenter);
                }
                if (String.isNotBlank(familyCode)) {
                    if (!mapCostCenterByFamily.containsKey(familyCode)) {
                        mapCostCenterByFamily.put(familyCode, new Set<String>());
                    }
                    if (String.isNotBlank(costCenter)) {
                        mapCostCenterByFamily.get(familyCode).add(costCenter);
                    }
                }
            }
        }

        EvaluationContext context = new EvaluationContext();
        context.sObjectName = sObjectName;
        context.ttc = ttc;
        context.costCenterSet = costCenterSet;
        context.deliveryDays = null;
        context.recordTypeName = recordTypeName;
        context.country = country;
        context.mapCostCenterByFamily = mapCostCenterByFamily;
        context.config = config;
        context.parentRecord = parentRecord;
        context.recordId = recordId;

        ApprovalEvaluator evaluator = resolveEvaluator(config);
        WR001_GetApprovalMatrixV2 wrapper = evaluator.evaluate(context);
        if (wrapper == null) {
            wrapper = new WR001_GetApprovalMatrixV2();
            wrapper.steps = new List<WR001_GetApprovalMatrixV2.Step>();
        } else if (wrapper.steps == null) {
            wrapper.steps = new List<WR001_GetApprovalMatrixV2.Step>();
        }

        parentRecord.put(APPROVAL_FIELD, JSON.serialize(wrapper));
        update parentRecord;
    }

    private static ApprovalEvaluator resolveEvaluator(Approval_Object_Config__mdt config) {
        String evaluatorClass = null;
        Map<String, SObjectField> fieldsMap = Approval_Object_Config__mdt.SObjectType.getDescribe().fields.getMap();

        if (fieldsMap.containsKey('Evaluator_Class__c')) {
            evaluatorClass = (String) config.get('Evaluator_Class__c');
        } else if (fieldsMap.containsKey('EvaluatorClass__c')) {
            evaluatorClass = (String) config.get('EvaluatorClass__c');
        }

        if (String.isBlank(evaluatorClass)) {
            return new DefaultApprovalEvaluator();
        }

        Type evaluatorType = Type.forName(evaluatorClass.trim());
        if (evaluatorType == null) {
            throw new CustomException('Evaluator class not found: ' + evaluatorClass);
        }

        Object instance = evaluatorType.newInstance();
        if (!(instance instanceof ApprovalEvaluator)) {
            throw new CustomException('Evaluator class must implement ApprovalProcessServiceV2.ApprovalEvaluator: ' + evaluatorClass);
        }

        return (ApprovalEvaluator) instance;
    }

    private static Approval_Object_Config__mdt getObjectConfig(String sObjectName) {
        List<Approval_Object_Config__mdt> configs = [
            SELECT
                SObject_API_Name__c,
                Amount_Field_API_Name__c,
                Country_Field_API_Name__c,
                Cost_Center_Field_API_Name__c,
                RecordType_DevName_Field__c,
                Bypass_Record_Types__c,
                Has_Child_Lines__c,
                Child_Line_Object_API__c,
                Child_Lookup_To_Parent__c,
                Child_Cost_Center_Field__c,
                Child_Family_Code_Field__c
            FROM Approval_Object_Config__mdt
            WHERE SObject_API_Name__c = :sObjectName
            LIMIT 1
        ];
        return configs.isEmpty() ? null : configs[0];
    }

    private static void validateConfig(Approval_Object_Config__mdt config) {
        if (String.isBlank(config.SObject_API_Name__c)) {
            throw new CustomException('SObject_API_Name__c is required in Approval_Object_Config__mdt.');
        }
        if (String.isBlank(config.RecordType_DevName_Field__c)) {
            throw new CustomException('RecordType_DevName_Field__c is required in Approval_Object_Config__mdt.');
        }
    }

    private static void validateConfigChildFields(Approval_Object_Config__mdt config) {
        if (String.isBlank(config.Child_Line_Object_API__c) || String.isBlank(config.Child_Lookup_To_Parent__c)) {
            throw new CustomException('Child line configuration is incomplete for ' + config.SObject_API_Name__c + '.');
        }
        if (config.Child_Lookup_To_Parent__c.contains('.')) {
            throw new CustomException('Child_Lookup_To_Parent__c must be a direct field API name.');
        }
        validateFieldPath(config.Child_Line_Object_API__c, config.Child_Cost_Center_Field__c);
        validateFieldPath(config.Child_Line_Object_API__c, config.Child_Family_Code_Field__c);
        validateFieldPath(config.Child_Line_Object_API__c, config.Child_Lookup_To_Parent__c);
    }

    private static String buildParentQuery(Approval_Object_Config__mdt config) {
        Set<String> fields = new Set<String>{ 'Id', APPROVAL_FIELD };
        if (String.isNotBlank(config.Amount_Field_API_Name__c)) {
            fields.add(config.Amount_Field_API_Name__c);
        }
        if (String.isNotBlank(config.Country_Field_API_Name__c)) {
            fields.add(config.Country_Field_API_Name__c);
        }
        if (String.isNotBlank(config.RecordType_DevName_Field__c)) {
            fields.add(config.RecordType_DevName_Field__c);
        }

        return 'SELECT ' + String.join(new List<String>(fields), ', ') + ' FROM ' + config.SObject_API_Name__c;
    }

    private static String buildChildQuery(Approval_Object_Config__mdt config) {
        Set<String> fields = new Set<String>{ 'Id' };
        if (String.isNotBlank(config.Child_Cost_Center_Field__c)) {
            fields.add(config.Child_Cost_Center_Field__c);
        }
        if (String.isNotBlank(config.Child_Family_Code_Field__c)) {
            fields.add(config.Child_Family_Code_Field__c);
        }

        return 'SELECT ' + String.join(new List<String>(fields), ', ') + ' FROM ' + config.Child_Line_Object_API__c;
    }

    private static String extractString(SObject obj, String fieldPath) {
        if (String.isBlank(fieldPath) || obj == null) {
            return null;
        }
        if (!fieldPath.contains('.')) {
            Object value = obj.get(fieldPath);
            return value == null ? null : String.valueOf(value);
        }

        List<String> parts = fieldPath.split('\\.');
        SObject currentObj = obj;
        for (Integer i = 0; i < parts.size() - 1; i++) {
            currentObj = currentObj == null ? null : currentObj.getSObject(parts[i]);
            if (currentObj == null) {
                return null;
            }
        }

        Object leafValue = currentObj.get(parts[parts.size() - 1]);
        return leafValue == null ? null : String.valueOf(leafValue);
    }

    private static Decimal extractDecimal(SObject obj, String fieldPath) {
        if (String.isBlank(fieldPath) || obj == null) {
            return null;
        }

        Object value;
        if (!fieldPath.contains('.')) {
            value = obj.get(fieldPath);
        } else {
            String stringValue = extractString(obj, fieldPath);
            if (String.isBlank(stringValue)) {
                return null;
            }
            value = Decimal.valueOf(stringValue);
        }

        if (value == null) {
            return null;
        }
        return Decimal.valueOf(String.valueOf(value));
    }

    private static Boolean isBypassedRecordType(String bypassConfig, String recordTypeName) {
        if (String.isBlank(bypassConfig) || String.isBlank(recordTypeName)) {
            return false;
        }

        for (String candidate : bypassConfig.split('[,;]')) {
            if (candidate != null && candidate.trim().equalsIgnoreCase(recordTypeName)) {
                return true;
            }
        }
        return false;
    }

    private static void validateFieldPath(String rootSObjectName, String fieldPath) {
        if (String.isBlank(fieldPath)) {
            return;
        }

        String currentTypeName = rootSObjectName;
        List<String> parts = fieldPath.split('\\.');

        for (Integer i = 0; i < parts.size(); i++) {
            String part = parts[i];
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(currentTypeName);
            if (sObjectType == null) {
                throw new CustomException('Unknown object in config: ' + currentTypeName);
            }

            Map<String, SObjectField> fieldMap = sObjectType.getDescribe().fields.getMap();
            if (!fieldMap.containsKey(part)) {
                throw new CustomException('Invalid field path "' + fieldPath + '" on object ' + rootSObjectName + '.');
            }

            if (i < parts.size() - 1) {
                Schema.DescribeFieldResult dfr = fieldMap.get(part).getDescribe();
                List<Schema.SObjectType> refs = dfr.getReferenceTo();
                if (refs == null || refs.isEmpty()) {
                    throw new CustomException('Invalid relationship segment "' + part + '" in path "' + fieldPath + '".');
                }
                currentTypeName = refs[0].getDescribe().getName();
            }
        }
    }

    public class CustomException extends Exception {}
}