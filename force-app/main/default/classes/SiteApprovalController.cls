public without sharing class SiteApprovalController {

    private static void dbg(String message) {
        System.debug(message);
    }

    public String token { get; set; }
    public SObject targetRecord { get; set; }
    public String objectLabel { get; set; }
    public List<Schema.FieldSetMember> fieldSetMembers { get; set; }

    public List<SObject> childRecords { get; set; }
    public List<Schema.FieldSetMember> childFieldMembers { get; set; }
    public Boolean hasChildren { get; set; }
    public String childObjectLabel { get; set; }

    public Boolean isError { get; set; }
    public String errorMessage { get; set; }
    public String comment { get; set; }

    public SiteApprovalController() {
        isError = false;
        hasChildren = false;
        token = ApexPages.currentPage().getParameters().get('token');
        dbg('🧭 SiteApprovalController init | token=' + token);
        
        if (String.isBlank(token)) {
            dbg('⛔ token missing');
            showError('Token manquant.');
            return;
        }
        initData();
    }

    private void initData() {
        try {
            dbg('🧭 initData start');
            List<Approval_Token__c> tokens = [
                SELECT Target_Record_ID__c, Status__c
                FROM Approval_Token__c
                WHERE Token__c = :token
                LIMIT 1
            ];
            if (tokens.isEmpty()) {
                showError('Lien invalide.');
                return;
            }
            if (tokens[0].Status__c != 'Pending') {
                showError('Ce lien a expiré ou a déjà été utilisé.');
                return;
            }
            dbg('✅ token verified');

            Id recId = tokens[0].Target_Record_ID__c;
            dbg('📌 target record=' + recId);

            Schema.DescribeSObjectResult objDescribe = recId.getSObjectType().getDescribe();
            String objApiName = objDescribe.getName();
            objectLabel = objDescribe.getLabel();
            dbg('🔎 object=' + objApiName + ' | label=' + objectLabel);

            Schema.FieldSet fs = objDescribe.FieldSets.getMap().get('Approval_Fields');
            if (fs == null) {
                showError('Configuration manquante : FieldSet "Approval_Fields" introuvable sur ' + objApiName);
                return;
            }

            fieldSetMembers = fs.getFields();
            dbg('📋 fieldSetMembers=' + fieldSetMembers.size());

            List<String> fields = new List<String>{'Id'};
            for (Schema.FieldSetMember f : fieldSetMembers) {
                fields.add(f.getFieldPath());
            }
            String query = 'SELECT ' + String.join(fields, ', ') + ' FROM ' + objApiName + ' WHERE Id = :recId LIMIT 1';
            dbg('🧾 parent query=' + query);

            targetRecord = Database.query(query);
            loadChildRecords(recId, objApiName);
        } catch (Exception e) {
            dbg('💥 initData error | msg=' + e.getMessage());
            showError('Erreur système : ' + e.getMessage());
        }
    }

    private void loadChildRecords(Id parentId, String parentObjName) {
        dbg('🧭 loadChildRecords start | parentId=' + parentId + ' | parentObjName=' + parentObjName);
        String childObjName = '';
        String lookupField = '';

        if (parentObjName.containsIgnoreCase('PurchaseOrder__c')) {
            childObjName = 'PurchasingLine__c';
            lookupField = 'PurchaseOrder__c';
        }

        if (String.isBlank(childObjName)) {
            return;
        }

        Schema.SObjectType childType = Schema.getGlobalDescribe().get(childObjName);
        if (childType == null) {
            dbg('⚠️ child object not found | childObjName=' + childObjName);
            return;
        }

        Schema.DescribeSObjectResult childDescribe = childType.getDescribe();
        if (childDescribe.FieldSets.getMap().containsKey('Approval_Line_Fields')) {
            childFieldMembers = childDescribe.FieldSets.getMap().get('Approval_Line_Fields').getFields();
            childObjectLabel = childDescribe.getLabelPlural();
            dbg('📋 child fieldSetMembers=' + childFieldMembers.size());

            List<String> childFields = new List<String>{'Id'};
            for (Schema.FieldSetMember f : childFieldMembers) {
                childFields.add(f.getFieldPath());
            }
            String qChild = 'SELECT ' + String.join(childFields, ', ') + ' FROM ' + childObjName + ' WHERE ' + lookupField + ' = :parentId';

            dbg('🧾 child query=' + qChild);
            childRecords = Database.query(qChild);
            hasChildren = !childRecords.isEmpty();
            dbg('🧩 hasChildren=' + hasChildren + ' | count=' + childRecords.size());
        }
    }

    public PageReference handleApprove() {
        return processAction(ApprovalProcessActionsController.STATUS_APPROVED);
    }

    public PageReference handleReject() {
        return processAction(ApprovalProcessActionsController.STATUS_REJECTED);
    }

    private void showError(String msg) {
        dbg('⛔ showError | msg=' + msg);
        isError = true;
        errorMessage = msg;
    }

    private PageReference processAction(String action) {
        try {
            dbg('🧭 processAction start | action=' + action);
            SiteApprovalController.processResponseFromSite(token, action, comment);
            PageReference pg = new PageReference('/s/success');
            pg.setRedirect(true);
            return pg;
        } catch (Exception e) {
            dbg('💥 processAction error | msg=' + e.getMessage());
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, e.getMessage()));
            return null;
        }
    }

    @AuraEnabled
    public static void processResponseFromSite(String token, String action, String comment) {
        dbg('🧭 processResponseFromSite start | action=' + action);
        Approval_Token__c t = [
            SELECT Target_Record_ID__c, Approver_Email__c
            FROM Approval_Token__c
            WHERE Token__c = :token
            LIMIT 1
        ];

        Boolean isApprove = isApproveAction(action);
        String finalComment = 'Approbation externe (' + t.Approver_Email__c + ') : ' + (String.isBlank(comment) ? '' : comment);
        dbg('✅ isApprove=' + isApprove + ' | targetRecord=' + t.Target_Record_ID__c);
        
        // This requires ApprovalProcessActionsController to be "without sharing"
        ApprovalProcessActionsController.approvProcessAction(t.Target_Record_ID__c, finalComment, isApprove);
        
        t.Status__c = 'Used';
        update t;
        dbg('🧾 token marked used | token=' + token);
    }

    private static Boolean isApproveAction(String action) {
        if (String.isBlank(action)) {
            return false;
        }

        String normalized = action.trim();
        if (normalized.equalsIgnoreCase(ApprovalProcessActionsController.STATUS_APPROVED)) {
            return true;
        }
        return false;
    }
}