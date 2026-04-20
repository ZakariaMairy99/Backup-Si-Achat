/**
 * @description Async processor for post-approval heavy operations (sharing, task, notifications).
 */
public without sharing class ApprovalAsyncProcessorV2 implements Queueable, Database.AllowsCallouts {
    private Set<Id> recordIds;
    private String actionType;
    private WR001_GetApprovalMatrixV2.Step currentStep;
    private WR001_GetApprovalMatrixV2.Step nextStep;

    public ApprovalAsyncProcessorV2(
        Set<Id> recordIds,
        String actionType,
        WR001_GetApprovalMatrixV2.Step currentStep,
        WR001_GetApprovalMatrixV2.Step nextStep
    ) {
        this.recordIds = (recordIds == null) ? new Set<Id>() : recordIds.clone();
        this.actionType = actionType;
        this.currentStep = currentStep;
        this.nextStep = nextStep;
    }

    public void execute(QueueableContext context) {
        System.attachFinalizer(new ApprovalAsyncFinalizer(this.recordIds, this.actionType));

        if (this.recordIds == null || this.recordIds.isEmpty() || this.nextStep == null) {
            return;
        }

        // Step A: grant manual access to next approvers.
        provideManualAccess();

        // Step B / C / D based on next step type.
        if (isExternalEmailStep(this.nextStep)) {
            processExternalEmailStep();
            return;
        }

        Id targetApproverId = resolveApproverId(this.nextStep);
        if (targetApproverId == null) {
            return;
        }

        String approverType = targetApproverId.getSObjectType().getDescribe().getName();
        if (approverType == 'User') {
            createTaskForUser(targetApproverId);
        } else if (approverType == 'Group') {
            notifyGroupMembers(targetApproverId);
        }
    }

    private void provideManualAccess() {
        Set<Id> grantedIds = new Set<Id>();
        Id mainApproverId = parseId(this.nextStep.ApprovalID);
        Id delegatedApproverId = parseId(this.nextStep.delegatedApprovalId);

        if (mainApproverId != null) {
            grantedIds.add(mainApproverId);
        }
        if (delegatedApproverId != null) {
            grantedIds.add(delegatedApproverId);
        }
        if (grantedIds.isEmpty()) {
            return;
        }

        Map<Id, Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id, Set<Id>>();
        for (Id recordId : this.recordIds) {
            mapSetGrantedToIdsByRecordId.put(recordId, new Set<Id>(grantedIds));
        }
        SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
    }

    private void createTaskForUser(Id userId) {
        List<Task> tasksToInsert = new List<Task>();
        for (Id recordId : this.recordIds) {
            String objectLabel = recordId.getSObjectType().getDescribe().getLabel();
            Task tsk = new Task();
            tsk.Subject = 'Approbation requise - ' + objectLabel;
            tsk.Description = 'Une action d\'approbation est requise sur cet enregistrement.';
            tsk.Status = 'Open';
            tsk.Priority = 'Normal';
            tsk.WhatId = recordId;
            tsk.OwnerId = userId;
            tasksToInsert.add(tsk);
        }
        if (!tasksToInsert.isEmpty()) {
            insert tasksToInsert;
        }
    }

    private void notifyGroupMembers(Id groupId) {
        Set<Id> userIds = new Set<Id>();
        for (GroupMember grpMember : EM015_Group.getListGroupMembersByGroupIds(new Set<Id>{ groupId })) {
            if (grpMember.UserOrGroupId != null && grpMember.UserOrGroupId.getSObjectType() == User.SObjectType) {
                userIds.add(grpMember.UserOrGroupId);
            }
        }
        if (userIds.isEmpty()) {
            return;
        }

        List<User> users = [SELECT Id, Name, Email FROM User WHERE Id IN :userIds AND IsActive = true AND Email != null];
        if (users.isEmpty()) {
            return;
        }

        List<Messaging.SingleEmailMessage> mailsToSend = new List<Messaging.SingleEmailMessage>();
        for (Id recordId : this.recordIds) {
            String objectLabel = recordId.getSObjectType().getDescribe().getLabel();
            String recordLink = URL.getOrgDomainUrl().toExternalForm() + '/' + recordId;
            for (User usr : users) {
                Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
                msg.setToAddresses(new List<String>{ usr.Email });
                msg.setSubject('Approbation requise - ' + objectLabel);
                msg.setHtmlBody(
                    'Bonjour ' + usr.Name + ',<br/><br/>' +
                    'Une action d\'approbation est requise sur un enregistrement <b>' + objectLabel + '</b>.<br/>' +
                    '<a href="' + recordLink + '">Ouvrir la fiche</a>'
                );
                mailsToSend.add(msg);
            }
        }

        if (!mailsToSend.isEmpty()) {
            Messaging.sendEmail(mailsToSend);
        }
    }

    private void processExternalEmailStep() {
        String email = this.nextStep.ApprovalName;
        if (String.isBlank(email)) {
            return;
        }

        for (Id recordId : this.recordIds) {
            UnivApprovalEngine.createTokenOnly(recordId, email);
            UnivApprovalEngine.sendEmailForPendingStep(recordId, email);
        }
    }

    private static Boolean isExternalEmailStep(WR001_GetApprovalMatrixV2.Step step) {
        return step != null && step.isUser == true && String.isBlank(step.ApprovalID);
    }

    private static Id resolveApproverId(WR001_GetApprovalMatrixV2.Step step) {
        if (step == null) {
            return null;
        }
        if (String.isNotBlank(step.delegatedApprovalId)) {
            return parseId(step.delegatedApprovalId);
        }
        if (String.isNotBlank(step.ApprovalID)) {
            return parseId(step.ApprovalID);
        }
        return null;
    }

    private static Id parseId(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            return (Id) value;
        } catch (Exception e) {
            return null;
        }
    }

    public class ApprovalAsyncFinalizer implements System.Finalizer {
        private Set<Id> recordIds;
        private String actionType;

        public ApprovalAsyncFinalizer(Set<Id> recordIds, String actionType) {
            this.recordIds = (recordIds == null) ? new Set<Id>() : recordIds.clone();
            this.actionType = actionType;
        }

        public void execute(System.FinalizerContext fc) {
            if (fc.getResult() == System.ParentJobResult.SUCCESS) {
                return;
            }

            Exception ex = fc.getException();
            String message = ex == null ? 'Unknown async error' : ex.getMessage();
            System.debug(
                LoggingLevel.ERROR,
                'ApprovalAsyncProcessorV2 failed | actionType=' + this.actionType +
                ' | records=' + String.valueOf(this.recordIds) +
                ' | result=' + String.valueOf(fc.getResult()) +
                ' | error=' + message
            );
        }
    }
}