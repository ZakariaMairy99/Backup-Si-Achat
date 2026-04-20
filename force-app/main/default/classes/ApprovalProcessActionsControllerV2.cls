/**
 * @description V2 controller bridging LWC to metadata-driven V2 service.
 */
public without sharing class ApprovalProcessActionsControllerV2 {
    private static final String STATUS_INITIAL = WR001_GetApprovalMatrixV2.STATUS_INITIAL;
    private static final String STATUS_APPROVED = WR001_GetApprovalMatrixV2.STATUS_APPOUVED;
    private static final String STATUS_REJECTED = WR001_GetApprovalMatrixV2.STATUS_REJECTED;
    private static final String STATUS_INPROGRESS = WR001_GetApprovalMatrixV2.STATUS_INPROGRESS;
    private static final String RECORD_STATUS_IN_VALIDATION = 'En cours de validation';
    private static final String RECORD_STATUS_APPROVED = 'Validé(e)';
    private static final String RECORD_STATUS_REJECTED = 'Rejeté(e)';
    private static final String APPROVAL_FIELD = 'TECH_ApprovalProcessSteps__c';
    private static final String STATUS_FIELD = 'Status__c';

    @AuraEnabled
    public static WR001_GetApprovalMatrixV2 getApprovalStepsJson(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('recordId is required.');
        }
        String sObjectName = recordId.getSObjectType().getDescribe().getName();
        SObject recordData = Database.query(
            'SELECT ' + APPROVAL_FIELD + ' FROM ' + sObjectName + ' WHERE Id = :recordId LIMIT 1'
        );
        String jsonStr = (String) recordData.get(APPROVAL_FIELD);
        if (String.isBlank(jsonStr)) {
            return null;
        }

        WR001_GetApprovalMatrixV2 wrapper = (WR001_GetApprovalMatrixV2) JSON.deserialize(jsonStr, WR001_GetApprovalMatrixV2.class);
        if (wrapper.steps == null) {
            wrapper.steps = new List<WR001_GetApprovalMatrixV2.Step>();
        }
        return wrapper;
    }

    @AuraEnabled
    public static void submitProcessAction(Id recordId, String comment) {
        if (recordId == null) {
            throw new AuraHandledException('recordId is required.');
        }
        try {
            ApprovalProcessServiceV2.setDefaultApprovalProcessSteps(recordId);
            WR001_GetApprovalMatrixV2 wrapper = getApprovalStepsJson(recordId);
            if (wrapper == null || wrapper.steps == null || wrapper.steps.isEmpty()) {
                return;
            }

            if (!hasAnyStepInProgress(wrapper)) {
                wrapper.steps[0].stepStatus = STATUS_INPROGRESS;
            }
            wrapper.processStatus = STATUS_INPROGRESS;
            updateApprovalWrapper(recordId, wrapper, RECORD_STATUS_IN_VALIDATION);
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    @AuraEnabled
    public static void approvProcessAction(Id recordId, String comment, Boolean isApprove) {
        if (recordId == null) {
            throw new AuraHandledException('recordId is required.');
        }
        if (isApprove == null) {
            throw new AuraHandledException('isApprove is required.');
        }

        try {
            WR001_GetApprovalMatrixV2 wrapper = getApprovalStepsJson(recordId);
            if (wrapper == null || wrapper.steps == null || wrapper.steps.isEmpty()) {
                throw new AuraHandledException('Aucune étape d\'approbation trouvée.');
            }

            Integer currentIndex = -1;
            for (Integer i = 0; i < wrapper.steps.size(); i++) {
                if (wrapper.steps[i].stepStatus == STATUS_INPROGRESS) {
                    currentIndex = i;
                    break;
                }
            }

            if (currentIndex < 0) {
                throw new AuraHandledException('Aucune étape en cours à traiter.');
            }

            WR001_GetApprovalMatrixV2.Step currentStep = wrapper.steps[currentIndex];
            WR001_GetApprovalMatrixV2.Step nextStep = (currentIndex + 1 < wrapper.steps.size())
                ? wrapper.steps[currentIndex + 1]
                : null;

            if (isApprove) {
                currentStep.stepStatus = STATUS_APPROVED;
                if (nextStep != null) {
                    nextStep.stepStatus = STATUS_INPROGRESS;
                    wrapper.processStatus = STATUS_INPROGRESS;
                    updateApprovalWrapper(recordId, wrapper, RECORD_STATUS_IN_VALIDATION);
                } else {
                    wrapper.processStatus = STATUS_APPROVED;
                    updateApprovalWrapper(recordId, wrapper, RECORD_STATUS_APPROVED);
                }
            } else {
                currentStep.stepStatus = STATUS_REJECTED;
                wrapper.processStatus = STATUS_REJECTED;
                updateApprovalWrapper(recordId, wrapper, RECORD_STATUS_REJECTED);
            }
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    @AuraEnabled
    public static String validateApprovalAction(Id recordId) {
        if (recordId == null) {
            return 'recordId is required.';
        }

        WR001_GetApprovalMatrixV2 wrapper;
        try {
            wrapper = getApprovalStepsJson(recordId);
        } catch (Exception ex) {
            return ex.getMessage();
        }
        if (wrapper == null || wrapper.steps == null || wrapper.steps.isEmpty()) {
            return 'Aucune étape active.';
        }

        WR001_GetApprovalMatrixV2.Step current;
        for (WR001_GetApprovalMatrixV2.Step step : wrapper.steps) {
            if (step.stepStatus == STATUS_INPROGRESS) {
                current = step;
                break;
            }
        }

        if (current == null) {
            return 'Aucune étape en cours.';
        }

        Id currentUserId = UserInfo.getUserId();
        Boolean canAct = false;
        if (!String.isBlank(current.delegatedApprovalId)) {
            Id delegatedId;
            try {
                delegatedId = (Id) current.delegatedApprovalId;
            } catch (Exception e) {
                delegatedId = null;
            }
            if (delegatedId != null && delegatedId.getSObjectType() == User.SObjectType && delegatedId == currentUserId) {
                canAct = true;
            }
        }

        if (!String.isBlank(current.ApprovalID)) {
            Id approverId;
            try {
                approverId = (Id) current.ApprovalID;
            } catch (Exception e) {
                return 'Étape invalide: identifiant approbateur incorrect.';
            }
            if (approverId.getSObjectType() == User.SObjectType && approverId == currentUserId) {
                canAct = true;
            } else if (approverId.getSObjectType() == Group.SObjectType) {
                List<GroupMember> gm = [
                    SELECT Id
                    FROM GroupMember
                    WHERE GroupId = :approverId AND UserOrGroupId = :currentUserId
                    LIMIT 1
                ];
                if (!gm.isEmpty()) {
                    canAct = true;
                }
            }
        }
        return canAct ? null : 'Vous n\'êtes pas l\'approbateur actuel.';
    }

    private static void updateApprovalWrapper(Id recordId, WR001_GetApprovalMatrixV2 wrapper, String statusValue) {
        SObject recordToUpdate = recordId.getSObjectType().newSObject(recordId);
        recordToUpdate.put(APPROVAL_FIELD, JSON.serialize(wrapper));

        Map<String, Schema.SObjectField> fieldMap =
            recordId.getSObjectType().getDescribe().fields.getMap();
        if (fieldMap.containsKey(STATUS_FIELD)) {
            recordToUpdate.put(STATUS_FIELD, statusValue);
        }
        update recordToUpdate;
    }

    private static Boolean hasAnyStepInProgress(WR001_GetApprovalMatrixV2 wrapper) {
        if (wrapper == null || wrapper.steps == null) {
            return false;
        }
        for (WR001_GetApprovalMatrixV2.Step step : wrapper.steps) {
            if (step.stepStatus == STATUS_INPROGRESS) {
                return true;
            }
        }
        return false;
    }
}