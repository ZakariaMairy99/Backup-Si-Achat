/**
 * @description       : Controller for Custom Approval Process Actions
 * @author            : D&A TECHNOLOGIES
 * @group             : 
 * @last modified on  : 2026-01-03
**/
public without sharing class ApprovalProcessActionsController {

    private static void dbg(String message){
        System.debug(message);
    }
    
    /**
     * @description Returns the appropriate final approval status based on object type
     * @param recordId The record being approved
     * @return 'Transformer en bon de commande' for PurchaseOrder, 'Validé(e)' for others
     */
    private static String getFinalApprovedStatus(Id recordId){
        String objectApiName = ObjectUtils.getObjectApiNameById(recordId);
        return (objectApiName == 'PurchaseOrder__c') ? 'Transformer en bon de commande' : STATUS_VALIDEE;
    }

    /**
     * @description Resolves the correct record status for the given recordId.
     *              For PurchaseOrder__c with Entete_D_Une_Demande_D_Achat record type,
     *              maps standard statuses to their DA-specific equivalents.
     *              For all other objects/record types, returns the defaultStatus unchanged.
     */

    private static String resolveStatus(Id recordId, String defaultStatus){
        // 1. If not a Purchase Order, return standard status
        if(ObjectUtils.getObjectApiNameById(recordId) != EM002_PurchaseOrder.SOBJECT_API_NAME) return defaultStatus;
        
        PurchaseOrder__c po = EM002_PurchaseOrder.getRecordByTypeRecordId(recordId);
        if(po == null) return defaultStatus;
        
        // 2. Logic for 'Entete_D_Une_Demande_D_Achat'
        if(po.RecordTypeId == EM002_PurchaseOrder.RT_ENTETE_DEMANDE_ACHAT || po.RecordTypeId == EM002_PurchaseOrder.RT_CONSULTATION_RESTREINTE){
            dbg('🔀 resolveStatus: mapping status for ' + EM002_PurchaseOrder.ENTETE_DEMANDE_ACHAT_RECORD_TYPE_DEV_NAME + ' | default=' + defaultStatus);
            if(defaultStatus == STATUS_ENCOURS_VALIDATION)           return EM002_PurchaseOrder.STATUS_DA_BEING_VALIDATED;
            if(defaultStatus == STATUS_ENCOURS_CREATION)             return EM002_PurchaseOrder.STATUS_DA_BEING_CREATED;
            if(defaultStatus == RECORD_STATUS_REJETEE)               return EM002_PurchaseOrder.STATUS_DA_REJECTED;
            if(defaultStatus == 'Transformer en bon de commande')    return EM002_PurchaseOrder.STATUS_VALIDEE;
        }
        // 3. Logic for 'Demande_de_Fourniture'
        else if(po.RecordTypeId == EM002_PurchaseOrder.RT_FOURNITURE){
            dbg('🔀 resolveStatus: mapping status for Demande de Fourniture | default=' + defaultStatus);
            // We only want to map the final approved status to "Validé(e)"
            if(defaultStatus == 'Transformer en bon de commande')    return STATUS_VALIDEE;
        }
        
        // 4. For all other PO record types (Catalog, etc.), return as is.
        return defaultStatus;
    }
    
    // CONSTANTS
    public final static String STATUS_INITIAL = 'Initiale';
    public final static String STATUS_APPROVED = 'Approuvé(e)';
    public final static String STATUS_REJECTED = 'Rejeté(e)';
    public final static String STATUS_INPROGRESS = 'En cours';
    public final static String STATUS_OBSERVATOR = 'Observateur';
    
    public final static String STATUS_ENCOURS_CREATION='En cours de création';
    public final static String STATUS_ENCOURS_VALIDATION='En cours de validation';
    public final static String RECORD_STATUS_REJETEE='Rejeté(e)';
    public final static String STATUS_VALIDEE='Validé(e)';
    
    public final static String SUBMIT_FOR_APPROVAL = 'Soumettre pour approbation';
    public final static String ADD_APPROVAL = 'Ajouter un approbateur';
    public final static String DELETE_APPROVAL = 'Supprimer un approbateur';

    @AuraEnabled
    public static String getSObjectAPINameFromId(Id recordId){
        dbg('🧭 getSObjectAPINameFromId start | recordId=' + recordId);
        return ObjectUtils.getObjectApiNameById(recordId);
    }
    
    @AuraEnabled
    public static WR001_GetApprovalMatrix getApprovalStepsJson(Id recordId){
        dbg('🧭 getApprovalStepsJson start | recordId=' + recordId);
        String techApprovalStepJson = ObjectUtils.getApprovalProcessStepsByrecordId(recordId);  
        dbg('🔎 techApprovalStepJson=' + techApprovalStepJson);
        if(String.isEmpty(techApprovalStepJson)) return null; 
        return (WR001_GetApprovalMatrix) JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class);   
    }
    
    /**
     * Logic executed when a user (Internal or External) Approves or Rejects
     */
    @AuraEnabled
    public static void approvProcessAction(Id recordId, String comment, boolean isApprove){
        dbg('🧭 approvProcessAction start | recordId=' + recordId + ' | isApprove=' + isApprove);
        try {
            Id userId = UserInfo.getUserId();
            String techApprovalStepJson = ObjectUtils.getApprovalProcessStepsByrecordId(recordId);
            dbg('🔎 techApprovalStepJson=' + techApprovalStepJson);
            WR001_GetApprovalMatrix wrapper = (WR001_GetApprovalMatrix)JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class); 
            
            WR001_GetApprovalMatrix.Step stp = wrapper.getInProgressStep();
            dbg('📌 inProgressStep=' + stp);
            String sobjectApiName = ObjectUtils.getObjectApiNameById(recordId);
            
            if(isApprove){
                dbg('✅ Approve branch');
                stp.setStepStatus(STATUS_APPROVED);
                WR001_GetApprovalMatrix.Step nextStep= wrapper.getNextStepElement(stp);
                dbg('➡️ nextStep=' + nextStep);
                
                if(nextStep != null){
                    dbg('🔜 next step exists, set to in progress');
                    nextStep.stepStatus = STATUS_INPROGRESS;
                    
                    // --- SEQUENTIAL LOGIC START ---
                    // If ApprovalID is null but ApprovalName is set, it's an External Email step
                    if(nextStep.ApprovalID == null && String.isNotBlank(nextStep.ApprovalName)){
                         dbg('📧 external email step | ApprovalName=' + nextStep.ApprovalName);
                         // Trigger the email now (It's their turn)
                         UnivApprovalEngine.sendEmailForPendingStep(recordId, nextStep.ApprovalName);
                    }
                    // If it's an Internal User/Group step
                    else if(nextStep.ApprovalID != null){
                        dbg('👤 internal step | ApprovalID=' + nextStep.ApprovalID);
                        createTask(recordId, nextStep); // Safe call (handled internally)
                    }
                    // --- SEQUENTIAL LOGIC END ---

                    if(stp.IsObservator){
                        dbg('👀 current step is observator');
                        ApprovalProcessService.createApprovalHistory(STATUS_OBSERVATOR,comment,userId,sobjectApiName,recordId,null);
                    }else{
                        ApprovalProcessService.createApprovalHistory(STATUS_APPROVED,comment,userId,sobjectApiName,recordId,nextStep);
                    }
                    dbg('📝 update tech steps with next approver');
                    updateTechApprovalStepField(recordId, wrapper,resolveStatus(recordId, STATUS_ENCOURS_VALIDATION),getApprovalIds(nextStep)); 
                    closeTask(recordId,userId);
                    
                    // Recursive call for Observators
                    if(nextStep.IsObservator){
                        dbg('🔁 next step is observator, auto-approve');
                        approvProcessAction(recordId,Label.ApprovalProcessActionsController_UserIsObservator, true);
                    }
                }else{
                    // No next step, process is fully Approved
                    dbg('🏁 no next step, process approved');
                    wrapper.processStatus = STATUS_APPROVED;
                    if(stp.IsObservator){
                        dbg('👀 current step is observator');
                        ApprovalProcessService.createApprovalHistory(STATUS_OBSERVATOR,comment,userId,sobjectApiName,recordId,null);
                    }else{
                        ApprovalProcessService.createApprovalHistory(STATUS_APPROVED,comment,userId,sobjectApiName,recordId,null);
                    }
                    dbg('📝 update tech steps with final status');
                    updateTechApprovalStepField(recordId, wrapper,resolveStatus(recordId, getFinalApprovedStatus(recordId)),null);
                    closeTask(recordId,userId);
                }
                
            }else{
                // Rejected
                dbg('❌ Reject branch');
                stp.setStepStatus(STATUS_REJECTED);
                wrapper.processStatus = STATUS_REJECTED;
                ApprovalProcessService.createApprovalHistory(STATUS_REJECTED,comment,userId,sobjectApiName,recordId,null);
                dbg('📝 update tech steps with rejection');
                updateTechApprovalStepField(recordId, wrapper,resolveStatus(recordId, RECORD_STATUS_REJETEE),null);  
            }
        }
        catch (Exception ex) {
            dbg('💥 approvProcessAction error | type=' + ex.getTypeName() + ' | msg=' + ex.getMessage());
            throw new AuraHandledException(ex.getMessage());   
        }
    }
    
    /**
     * Logic executed when the process is first submitted
     */
    @AuraEnabled
    public static void submitProcessAction(Id recordId, String comment){
        dbg('🧭 submitProcessAction start | recordId=' + recordId);
        try{
            Set<Id> usrOrGrpIds = new Set<Id>();
            Id userId = UserInfo.getUserId();
            dbg('👤 userId=' + userId);
            ApprovalProcessService.setDefaultApprovalProcessSteps(recordId);
            
            String techApprovalStepJson = ObjectUtils.getApprovalProcessStepsByrecordId(recordId);
            dbg('🔎 techApprovalStepJson=' + techApprovalStepJson);
            WR001_GetApprovalMatrix wrapper = (WR001_GetApprovalMatrix)JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class); 
            
            if( wrapper!=null && wrapper.steps.size()>0){
                dbg('📦 wrapper steps=' + wrapper.steps.size());
                wrapper.steps[0].stepStatus = STATUS_INPROGRESS;
                wrapper.processStatus = STATUS_INPROGRESS;
                dbg('📝 update tech steps for first step');
                updateTechApprovalStepField(recordId, wrapper, resolveStatus(recordId, STATUS_ENCOURS_VALIDATION),getApprovalIds( wrapper.steps[0]));
                
                // --- FIRST STEP LOGIC START ---
                WR001_GetApprovalMatrix.Step firstStep = wrapper.steps[0];
                if(firstStep != null) {
                    // Check for External Email
                    if(firstStep.ApprovalID == null && String.isNotBlank(firstStep.ApprovalName)){
                         dbg('📧 first step external email | ApprovalName=' + firstStep.ApprovalName);
                         UnivApprovalEngine.sendEmailForPendingStep(recordId, firstStep.ApprovalName);
                    }
                    // Check for Internal User/Group
                    else if(firstStep.ApprovalID != null){
                        dbg('👤 first step internal | ApprovalID=' + firstStep.ApprovalID);
                        createTask(recordId, firstStep); // Safe call
                    }
                }
                // --- FIRST STEP LOGIC END ---
                
                dbg('🧾 create approval history for submit');
                ApprovalProcessService.createApprovalHistory(SUBMIT_FOR_APPROVAL ,comment,userId,ObjectUtils.getObjectApiNameById(recordId),recordId,null);
                
                // Auto-approve logic if submitter is the first approver
                if(!wrapper.steps[0].isUser && wrapper.steps[0].ApprovalID != null){
                    dbg('🔁 auto-approve check for group first step');
                    list<GroupMember> listGM = EM015_Group.getListGroupMembersByGroupIds(new Set<Id>{wrapper.steps[0].ApprovalID});
                    for(GroupMember gm:listGM){
                        if(gm.UserOrGroupId == userId ){
                            dbg('✅ submitter in group, auto-approving');
                            approvProcessAction(recordId, '', true);
                            break;
                        }
                    }
                }else if (wrapper.steps[0].isUser && wrapper.steps[0].ApprovalID != null && wrapper.steps[0].ApprovalID == userId){
                    dbg('✅ submitter is first approver, auto-approving');
                    approvProcessAction(recordId, '', true);
                }
                
                // Manual Sharing Logic
                for(WR001_GetApprovalMatrix.Step step : wrapper.steps){
                    if(step.ApprovalID != null && step.ApprovalID != ''){
                        usrOrGrpIds.add(step.ApprovalID);
                    }
                    if(step.delegatedApprovalId != null && step.delegatedApprovalId != ''){
                        usrOrGrpIds.add(step.delegatedApprovalId);
                    }
                }
                
                if(usrOrGrpIds.size() > 0){
                    dbg('🔐 manual sharing for approvers | count=' + usrOrGrpIds.size());
                    Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();
                    mapSetGrantedToIdsByRecordId.put(recordId,usrOrGrpIds);
                    SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
                }
            } 
        }catch(AuraHandledException ex){
            dbg('💥 AuraHandledException | line=' + ex.getLineNumber() + ' | msg=' + ex.getMessage());
            throw ex;
        }catch(Exception ex){
            dbg('💥 submitProcessAction error | line=' + ex.getLineNumber() + ' | msg=' + ex.getMessage());
            throw new AuraHandledException(ex.getMessage());
        }
    }
    
    /**
     * Logic executed when adding a new approver (User, Group, or Email)
     */
    @AuraEnabled
    public static void addApprover(Id recordId, Id groupId, String groupName, Id userIdToAdd, String userName, String email, Integer stepOrder, Boolean IsObservator, Boolean isBefore, String comment){
        dbg('🧭 addApprover start | recordId=' + recordId + ' | stepOrder=' + stepOrder + ' | isBefore=' + isBefore);
        try{
            Set<Id> usrOrGrpIds = new Set<Id>();
            Id userId = UserInfo.getUserId();
            String techApprovalStepJson = ObjectUtils.getApprovalProcessStepsByrecordId(recordId);
            dbg('🔎 techApprovalStepJson=' + techApprovalStepJson);
            WR001_GetApprovalMatrix wrapperResult = new WR001_GetApprovalMatrix();
            
            // Track if we need to trigger external engine
            Boolean isExternalEmail = String.isNotBlank(email);
            if(isExternalEmail){
                dbg('📧 external email approver=' + email);
            }

            if(!ObjectUtils.IsEmpty(techApprovalStepJson)){
                WR001_GetApprovalMatrix wrapper = (WR001_GetApprovalMatrix)JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class);
                wrapperResult.processStatus = wrapper.processStatus;
                
                List<WR001_GetApprovalMatrix.Step> stepsToUpdate = new List<WR001_GetApprovalMatrix.Step>();
                Integer count = 0;
                String title;
                
                for(WR001_GetApprovalMatrix.step stp :wrapper.steps){
                    count++;
                    if(isBefore){
                        if(stp.orderStep == stepOrder && stp.stepStatus == STATUS_INITIAL){
                            dbg('➕ inserting step before | order=' + stepOrder);
                            WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();
                            
                            step.orderStep = count;
                            step.createdbyid = userId;
                            step.stepStatus = STATUS_INITIAL;
                            step.createTask = true;
                            step.IsObservator = IsObservator;
                            
                            if(groupId != null  && groupName != null){
                                dbg('👥 add group approver | groupId=' + groupId);
                                step.isUser = false;
                                step.ApprovalName = groupName;
                                step.ApprovalID = groupId;
                                title = String.format(Label.ApprovalProcessActionsController_AddGroupAsApprover, new List<String> {groupName});
                            }else if(userIdToAdd != null){
                                dbg('👤 add user approver | userId=' + userIdToAdd);
                                step.isUser = true;
                                step.ApprovalName = userName; 
                                step.ApprovalID = userIdToAdd ;
                                title = String.format(Label.ApprovalProcessActionsController_AddUserAsApprover, new List<String> {userName});
                            }else if(isExternalEmail){
                                dbg('📧 add external email approver');
                                step.isUser = true; // Treated as user for display compatibility
                                step.ApprovalName = email; 
                                step.ApprovalID = null;
                                title = 'Ajout de l\'approbateur externe par email: ' + email;
                            }

                            stepsToUpdate.add(step);
                            count++;
                            stp.orderStep = count;
                            stepsToUpdate.add(stp);

                            if(step.ApprovalID != null && step.ApprovalID != ''){
                                usrOrGrpIds.add(step.ApprovalID);
                            }
                            
                        }else{
                            stp.orderStep = count;
                            stepsToUpdate.add(stp);
                        }
                    }else{
                        // AFTER Logic
                        if(stp.orderStep == stepOrder ){
                            dbg('➕ inserting step after | order=' + stepOrder);
                            stp.orderStep = count;
                            stepsToUpdate.add(stp);
                            
                            WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();
                            count++;
                            step.orderStep = count;
                            step.stepStatus = STATUS_INITIAL;
                            step.createTask = true;
                            step.IsObservator = IsObservator;
                            step.createdbyid = userId;

                            if(groupId != null  && groupName != null){
                                dbg('👥 add group approver | groupId=' + groupId);
                                step.isUser = false;
                                step.ApprovalName = groupName;
                                step.ApprovalID = groupId;
                                title = String.format(Label.ApprovalProcessActionsController_AddGroupAsApprover, new List<String> {groupName});
                            }else if(userIdToAdd != null){
                                dbg('👤 add user approver | userId=' + userIdToAdd);
                                step.isUser = true;
                                step.ApprovalName = userName; 
                                step.ApprovalID = userIdToAdd ;
                                title = String.format(Label.ApprovalProcessActionsController_AddUserAsApprover, new List<String> {userName});
                            }else if(isExternalEmail){
                                dbg('📧 add external email approver');
                                step.isUser = true;
                                step.ApprovalName = email; 
                                step.ApprovalID = null;
                                title = 'Ajout de l\'approbateur externe par email: ' + email;
                            }

                            stepsToUpdate.add(step);
                            if(step.ApprovalID != null && step.ApprovalID != ''){
                                usrOrGrpIds.add(step.ApprovalID);
                            }
                        }else{
                            stp.orderStep = count;
                            stepsToUpdate.add(stp);
                        } 
                    }
                }
                
                wrapperResult.steps = stepsToUpdate;
                dbg('📝 update tech steps after addApprover');
                updateTechApprovalStepField(recordId,wrapperResult,null,null);
                ApprovalProcessService.createApprovalHistory(title,comment,userId,ObjectUtils.getObjectApiNameById(recordId),recordId,null);  
                
                // --- INJECTION LOGIC ---
                // Only create the Token Record. DO NOT send email yet.
                // The email will be sent later when status becomes "En cours".
                if(isExternalEmail){
                    dbg('🔑 create external token only');
                    UnivApprovalEngine.createTokenOnly(recordId, email);
                }
                // -----------------------

                if(usrOrGrpIds.size() > 0){
                    dbg('🔐 manual sharing for new approver(s) | count=' + usrOrGrpIds.size());
                    Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();
                    mapSetGrantedToIdsByRecordId.put(recordId,usrOrGrpIds);
                    SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
                }       
            }
        }catch(Exception ex){
            dbg('💥 addApprover error | line=' + ex.getLineNumber() + ' | msg=' + ex.getMessage());
            throw new AuraHandledException(ex.getMessage());
        }
    }
    
    @AuraEnabled
    public static String deleteApprover(Id recordId,integer stepOrder, String groupOrUserName, String comment){
        dbg('🧭 deleteApprover start | recordId=' + recordId + ' | stepOrder=' + stepOrder);
        try{
            String msg = null;
            id userId = UserInfo.getUserId();
            Integer count = 0 ;
            String techApprovalStepJson = ObjectUtils.getApprovalProcessStepsByrecordId(recordId);
            WR001_GetApprovalMatrix wrapperResult = new WR001_GetApprovalMatrix();
            if(!ObjectUtils.IsEmpty(techApprovalStepJson)){
                dbg('🔎 techApprovalStepJson found');
                WR001_GetApprovalMatrix wrapper = (WR001_GetApprovalMatrix)JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class);
                wrapperResult.processStatus = wrapper.processStatus;
                list<WR001_GetApprovalMatrix.Step> stepResult = new list<WR001_GetApprovalMatrix.Step>();
                for(WR001_GetApprovalMatrix.step stp :wrapper.steps){
                    WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();
                    if(stp.orderStep == stepOrder){
                        if( stp.stepStatus == STATUS_APPROVED  || stp.stepStatus == STATUS_REJECTED || stp.createdbyid != userId){
                            dbg('⛔ cannot delete approver | status=' + stp.stepStatus + ' | createdById=' + stp.createdbyid);
                            msg=Label.ApprovalProcessActionsController_YouCantDeleteThisApprover;
                        }else{ continue; }
                    }else{
                        count ++;
                        step = stp;
                        step.orderStep = count;
                        stepResult.add(step);
                    }
                }
                wrapperResult.steps = stepResult;
                if(String.isEmpty(msg)){
                    dbg('📝 update tech steps after deleteApprover');
                    updateTechApprovalStepField(recordId,wrapperResult,null,null);
                    ApprovalProcessService.createApprovalHistory('Supprimer l\'approbateur : ' + groupOrUserName ,comment,userId,ObjectUtils.getObjectApiNameById(recordId),recordId,null);            
                } 
            }
            return msg;
        }catch(Exception ex){
            dbg('💥 deleteApprover error | msg=' + ex.getMessage());
            throw new AuraHandledException(ex.getMessage());
        }
    }
    
    @AuraEnabled 
    public static String validateApprovalAction(Id recordId){
        dbg('🧭 validateApprovalAction start | recordId=' + recordId);
        Id userId = UserInfo.getUserId();
        String techApprovalStepJson = ObjectUtils.getApprovalProcessStepsByrecordId(recordId);
        if(!ObjectUtils.IsEmpty(techApprovalStepJson)){
            set<id> setMemberFroupId= new set<id>();
            WR001_GetApprovalMatrix wrapper = (WR001_GetApprovalMatrix)JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class); 
            WR001_GetApprovalMatrix.Step stp = wrapper.getInProgressStep();
            dbg('📌 inProgressStep=' + stp);
            if(stp!=null && !stp.isUser && stp.ApprovalID != null){
                dbg('👥 group approver check');
                list<GroupMember> listGM = EM015_Group.getListGroupMembersByGroupIds(new Set<Id>{stp.ApprovalID});
                for(GroupMember gm:listGM){ setMemberFroupId.add(gm.UserOrGroupId); }
            }
            if(stp!=null && stp.delegatedIsUser != null && !stp.delegatedIsUser && stp.delegatedApprovalId != null){
                dbg('👥 delegated group approver check');
                list<GroupMember> listGM = EM015_Group.getListGroupMembersByGroupIds(new Set<Id>{stp.delegatedApprovalId});
                for(GroupMember gm:listGM){ setMemberFroupId.add(gm.UserOrGroupId); }
            }
            if( stp != null && (  (stp.isUser && stp.ApprovalID == userId) ||
                                ( stp.delegatedIsUser != null && stp.delegatedIsUser && stp.delegatedApprovalId == userId ) ||
                                (!stp.isUser && setMemberFroupId.contains(userId) ))){
                                    dbg('✅ user is current approver');
                                    return null;
                                }else{ return Label.ApprovalProcessActionsController_YouAreNotCurrentApprover; }
        }else{ return Label.ApprovalProcessActionsController_RecordNotSubmittedForApprobation; }
    }
    
    @AuraEnabled 
    public static Boolean validateobjectApprovalAction(Id recordId){
        dbg('🧭 validateobjectApprovalAction start | recordId=' + recordId);
        String sObjectName = ObjectUtils.getObjectApiNameById(recordId);
        Boolean isTrue = true;

        // Bypass CountLine check for Entete_D_Une_Demande_D_Achat record type (no lines)
        if(sObjectName == EM002_PurchaseOrder.SOBJECT_API_NAME && String.isNotBlank(EM002_PurchaseOrder.RT_ENTETE_DEMANDE_ACHAT)){
            try{
                List<SObject> rtRecords = ObjectUtils.getRecordById(sObjectName, 'id, RecordTypeId', new Set<Id>{recordId});
                if(rtRecords != null && !rtRecords.isEmpty() &&
                   String.valueOf(rtRecords.get(0).get('RecordTypeId')) == EM002_PurchaseOrder.RT_ENTETE_DEMANDE_ACHAT){
                    dbg('⏩ bypass CountLine check for ' + EM002_PurchaseOrder.ENTETE_DEMANDE_ACHAT_RECORD_TYPE_DEV_NAME + ' record type');
                    return true;
                }
            }catch(Exception e){ /* continue with normal validation */ }
        }

        if(sObjectName == EM002_PurchaseOrder.SOBJECT_API_NAME && String.isNotBlank(EM002_PurchaseOrder.RT_CONSULTATION_RESTREINTE)){
            try{
                List<SObject> rtRecords = ObjectUtils.getRecordById(sObjectName, 'id, RecordTypeId', new Set<Id>{recordId});
                if(rtRecords != null && !rtRecords.isEmpty() &&
                   String.valueOf(rtRecords.get(0).get('RecordTypeId')) == EM002_PurchaseOrder.RT_CONSULTATION_RESTREINTE){
                    dbg('⏩ bypass CountLine check for ' + EM002_PurchaseOrder.CONSULTATION_RESTREINTE_RECORD_TYPE_DEV_NAME + ' record type');
                    return true;
                }
            }catch(Exception e){ /* continue with normal validation */ }
        }

        try{
            List<sObject> records = ObjectUtils.getRecordById(sObjectName, 'id, CountLine__c', new Set<Id>{recordId});
            if( records!=null && records.size()>0 && ( (Decimal)records.get(0).get('CountLine__c') ) == 0){
                dbg('⚠️ CountLine__c is 0');
                isTrue = false ;
            }
        }catch(Exception e){ return isTrue; }
        return isTrue;
    }

    @AuraEnabled 
    public static Boolean checkLineAssetOrChargeType(Id recordId){
        dbg('🧭 checkLineAssetOrChargeType start | recordId=' + recordId);
        List<PurchasingLine__c> getListByPoIds = EM004_PurchasingLine.getListPoId(new Set<Id> {recordId});
        if(getListByPoIds != null && getListByPoIds.size() > 0){
            PurchasingLine__c p = getListByPoIds.get(0);
            for (PurchasingLine__c pL :getListByPoIds){
                if (pL.get('AccountAssignement__c') != p.get('AccountAssignement__c')){ return false; }  
            }
        }
        return true;
    }
    
    @AuraEnabled 
    public static String validateInitApprovalAction(Id recordId){
        dbg('🧭 validateInitApprovalAction start | recordId=' + recordId);
        String sObjectName = ObjectUtils.getObjectApiNameById(recordId);
        String statusField = ObjectUtils.getStatusFieldApiName(sObjectName);
        List<SObject> records = Database.query('select id,' + statusField + ' from ' + sObjectName + ' where id = :recordId');
        for(SObject obj : records){
            String expectedCreationStatus = resolveStatus(recordId, STATUS_ENCOURS_CREATION);
            if(obj.get(statusField) != expectedCreationStatus){
                dbg('⛔ record not in creation | expected=' + expectedCreationStatus + ' | actual=' + obj.get(statusField));
                return Label.ApprovalProcessActionsController_RecordMustBeInCreationToSubmitIt;
            }
            return null;
        }
        return Label.LTNG_InternalErrorContactAdmin;
    }
    
    public static void updateTechApprovalStepField(Id recordId, WR001_GetApprovalMatrix wrapper, String status, String approvalId){
        dbg('🧭 updateTechApprovalStepField start | recordId=' + recordId + ' | status=' + status + ' | approvalId=' + approvalId);
        String sObjectName = ObjectUtils.getObjectApiNameById(recordId);
        String statusField = ObjectUtils.getStatusFieldApiName(sObjectName); // Dynamic lookup

        List<SObject> records = Database.query('SELECT TECH_ApprovalProcessSteps__c, ' + statusField + ' FROM ' + sObjectName + ' WHERE Id = :recordId');
        for(SObject obj : records){
            if(status != null){
                obj.put(statusField, status); // Dynamic Put
                obj.put('TECH_ApprovalsID__c', approvalId); 
            }
            else if(approvalId != null){
                obj.put('TECH_ApprovalsID__c', approvalId); 
            }
            obj.put('TECH_ApprovalProcessSteps__c', JSON.serialize(wrapper));
        }
        ObjectUtils.updateByPassingValidation(records);
    }
    
    /**
     * @description Creates a Task. Wrapped in try/catch to protect Guest User flow.
     */
    public static void createTask(id recordId, WR001_GetApprovalMatrix.Step nextStep){
        dbg('🧭 createTask start | recordId=' + recordId);
        try {
            String sobjectName = ObjectUtils.getObjectNameById(recordId);
            String subjectTask = String.format(Label.ApprovalProcessActionsController_ApprobationTaskSubject, new List<String>{sobjectName});
            String descriptionTask = String.format(Label.ApprovalProcessActionsController_ApprobationtaskDescription, new List<String>{sobjectName});
            Id RecordTypeId = (Id) DM000_sObjectDescriber.getRecordById(ObjectUtils.getObjectApiNameById(recordId) , 'recordTypeId', new Set<Id>{recordId})[0].get('recordTypeId');
            String RecordTypeName = ObjectUtils.getRecordTypeLabelById(ObjectUtils.getObjectApiNameById(recordId), RecordTypeId);
            Id userOrGrp;
            
            if(nextStep.delegatedApprovalId != null){
                userOrGrp = nextStep.delegatedApprovalId;
            }else{
                userOrGrp = nextStep.ApprovalID;
            }
            
            String ApprovalSobjectName = ObjectUtils.getObjectApiNameById(userOrGrp);
            if( ApprovalSobjectName.equalsIgnoreCase('User') ){
                dbg('👤 create task for user | ownerId=' + userOrGrp);
                Task tsk = new Task();
                tsk.Subject = RecordTypeName != null ?  subjectTask +' (' +RecordTypeName +' )' : subjectTask ;
                tsk.Description = descriptionTask;
                tsk.Status = 'Open';
                tsk.Priority = 'Normal';
                tsk.WhatId = recordId;
                tsk.OwnerId = userOrGrp;
                Database.DMLOptions dlo = new Database.DMLOptions();
                dlo.EmailHeader.triggerUserEmail = true;
                Database.insert(tsk,dlo);

            }else if( ApprovalSobjectName.equalsIgnoreCase('Group') ){
                dbg('👥 create task notifications for group | groupId=' + userOrGrp);
                Map<Id,String> mapBodyByUsrId = new Map<Id,String>();
                Set<Id> userIds = new Set<Id>();  
                
                for( GroupMember grpMember: EM015_Group.getListGroupMembersByGroupIds(new Set<Id>{userOrGrp}) ){
                    if(ObjectUtils.getObjectApiNameById(grpMember.UserOrGroupId).equalsIgnoreCase('User')){
                        userIds.add(grpMember.UserOrGroupId);
                    }
                }
                
                if(userIds.size() > 0){
                    List<sObject> recordListInfo = ObjectUtils.getRecordById(ObjectUtils.getObjectApiNameById(recordId),'Id,Name',new Set<Id>{recordId});
                    for(User usr : (List<User>)ObjectUtils.getRecordById('User', 'Id,Name', userIds) ){
                        String recordName = '';
                        if(recordListInfo.size() > 0){
                            recordName = (String)recordListInfo.get(0).get('Name');
                        }
                        String link = URL.getSalesforceBaseUrl().toExternalForm() + '/' + recordId;
                        String bodyHtml = String.format(Label.ApprovalProcessActionsController_HtmlBodyForNotif, 
                                                        new List<String>{usr.Name,UserInfo.getName(),sobjectName,recordName,descriptionTask,link});
                        mapBodyByUsrId.put(usr.Id,bodyHtml);
                    }             
                }
                
                if(mapBodyByUsrId.size() > 0){
                    dbg('📨 send notification emails | count=' + mapBodyByUsrId.size());
                    sendNotifMailToGrpMembers(subjectTask,mapBodyByUsrId);
                }
            }
        } catch (Exception e) {
            dbg('⚠️ createTask warning | msg=' + e.getMessage());
        }
    }
    
    public static void sendNotifMailToGrpMembers(String mailSubject,Map<Id,String> mapBodyByUsrId){
        dbg('🧭 sendNotifMailToGrpMembers start | count=' + mapBodyByUsrId.size());
        List<Messaging.SingleEmailMessage> mailsToSend= new List<Messaging.SingleEmailMessage>();
        for(Id userId :mapBodyByUsrId.keySet()){
            Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
            msg.setHtmlBody(mapBodyByUsrId.get(userId));
            msg.setsubject(mailSubject);
            msg.setToAddresses(new List<String>{userId});
            mailsToSend.add(msg);
        } 
        if(mailsToSend.size() > 0){
            dbg('📨 sending email batch | count=' + mailsToSend.size());
            Messaging.sendEmail(mailsToSend);
        }
    } 
    
    public static void closeTask (id recordId, id userId){
        dbg('🧭 closeTask start | recordId=' + recordId + ' | userId=' + userId);
        list<task>lstTasktoUpdate = new list<task>([select id from task where WhatId = :recordId and OwnerId = :userId and Status = 'Open']);
        for(task tsk :lstTasktoUpdate){
            tsk.status ='Completed';
        }
        if(lstTasktoUpdate != null && lstTasktoUpdate.size()>0){
            dbg('✅ closing tasks | count=' + lstTasktoUpdate.size());
            ObjectUtils.updateByPassingValidation(lstTasktoUpdate);
        }
    }
    
    public static string getApprovalIds(WR001_GetApprovalMatrix.Step step){
        dbg('🧭 getApprovalIds start | step=' + step);
        if(step.ApprovalID != null){
            if(step.delegatedApprovalId != null){
                if(step.delegatedIsUser != null && step.delegatedIsUser){
                    return  step.delegatedApprovalId;
                }else{
                    string returnId = '';
                    list<GroupMember> listGM = EM015_Group.getListGroupMembersByGroupIds(new Set<Id>{step.delegatedApprovalId});
                    for(GroupMember gm:listGM){ returnId=returnId+gm.UserOrGroupId +';'; } 
                    return returnId;
                }
            }else{
                if(step.isUser){ return  step.ApprovalID;
                }else{
                    string returnId = '';
                    list<GroupMember> listGM = EM015_Group.getListGroupMembersByGroupIds(new Set<Id>{step.ApprovalID});
                    for(GroupMember gm:listGM){ returnId=returnId+gm.UserOrGroupId +';'; }
                    return returnId;
                }
            }
        }
        return null;
    }

    @AuraEnabled
    public static Integer getNumberOfFilesByRecordId(Id recordId){
        dbg('🧭 getNumberOfFilesByRecordId start | recordId=' + recordId);
        Integer nbr = 0;
        List<ContentVersion> contVerList = DM011_UploadFile.getListByLinkedEntityId(recordId);
        if( contVerList != null && contVerList.size() > 0 ){
            if(ObjectUtils.getObjectApiNameById(recordId).equalsIgnoreCase('TechnicalPayment__c')){
                 TechnicalPayment__c techPamnt = (TechnicalPayment__c)ObjectUtils.getRecordById('TechnicalPayment__c','Id,Name,RecordTypeId', new set<Id>{recordId}).get(0);
                 for(ContentVersion cv : contVerList){ if(cv.Title.contains(techPamnt.Name)){ nbr++; } }
                 if( (techPamnt.RecordTypeId == EM037_TechnicalPayment.RT_RefundsPPR || 
                     techPamnt.RecordTypeId == EM037_TechnicalPayment.RT_ProfitParticipations || 
                     techPamnt.RecordTypeId == EM037_TechnicalPayment.RT_ProfitParticipationsSubscription || 
                     techPamnt.RecordTypeId == EM037_TechnicalPayment.RT_CoinsuranceRegulations || 
                     techPamnt.RecordTypeId == EM037_TechnicalPayment.RT_IllnessRegulationsWrongly) && (nbr<2) ){ nbr = 0 ;
                }else if(techPamnt.RecordTypeId == EM037_TechnicalPayment.RT_CFGAndIC && (nbr<3) ){ nbr = 0 ; }
            }else{ nbr = contVerList.size(); }
        }
        return nbr;   
    }
    
    @AuraEnabled
    public static String checkRequiredFields(Id recordId){
        dbg('🧭 checkRequiredFields start | recordId=' + recordId);
        String objectName = ObjectUtils.getObjectApiNameById(recordId);
        List<String> fieldLst = new List<String>();

        if(objectName.equalsIgnoreCase('Account')){
            List<Account> accLst = (List<Account>) ObjectUtils.getRecordById('Account', 'Id,MethodOfPayment__c,PaymentTerms__c', new Set<Id>{recordId});
            if( accLst != null && accLst.size()>0 ){
                if(accLst.get(0).MethodOfPayment__c == null || accLst.get(0).MethodOfPayment__c == ''){ fieldLst.add('"Méthode de paiment"'); }
                if(accLst.get(0).PaymentTerms__c == null || accLst.get(0).PaymentTerms__c == ''){ fieldLst.add('"Condition de paiement"'); }
                if(fieldLst.size()>0){ return String.format(Label.ApprovalProcessActionsController_RequiredFieldsBeforeApprobation, new List<String> {String.join(fieldLst, ' , ' )}); }
            }
        }else if(objectName.equalsIgnoreCase('Invoice__c')){
             List<Invoice__c> invLst = (List<Invoice__c>) ObjectUtils.getRecordById('Invoice__c', 'Id,RecordTypeId,PostingDate__c,PaymentMethod__c,PaymentCondition__c,InvoiceDate__c,SupplierInvoiceNumber__c,TotalAmountTTC__c,Invoice__r.TotalAmountTTC__c', new Set<Id>{recordId});
            if(invLst != null && invLst.size()>0 ){
                if(invLst.get(0).PostingDate__c == null){ fieldLst.add('"Date comptable de facture"'); }
                if(invLst.get(0).PaymentMethod__c == null){ fieldLst.add('"Mode de paiement"'); }
                if(invLst.get(0).PaymentCondition__c == null){ fieldLst.add('"Conditions de paiement"'); }
                if(invLst.get(0).InvoiceDate__c == null){ fieldLst.add('"Date de facture"'); }
                if(invLst.get(0).SupplierInvoiceNumber__c == null){ fieldLst.add('"N° de facture fournisseur"'); }
                if(fieldLst.size()>0){ return String.format(Label.ApprovalProcessActionsController_RequiredFieldsBeforeApprobation, new List<String> {String.join(fieldLst, ' , ' )}); }
                if(invLst.get(0).RecordTypeId == EM012_Invoice.RT_Avoir && invLst.get(0).TotalAmountTTC__c > invLst.get(0).Invoice__r.TotalAmountTTC__c){ return Label.AvoirTTCAmountGreaterThanInvoiceTTCAmout; }
            }
        }else if(objectName.equalsIgnoreCase('PurchaseOrder__c')){
             List<PurchaseOrder__c> poLst = (List<PurchaseOrder__c>) ObjectUtils.getRecordById('PurchaseOrder__c', 'Id,Supplier__c,RecordTypeId', new Set<Id>{recordId});
            if(poLst != null && poLst.size()>0 && poLst.get(0).Supplier__c == null && poLst.get(0).RecordTypeId == EM002_PurchaseOrder.RT_HORS_CATALOGUE ){ return String.format(Label.ApprovalProcessActionsController_RequiredFieldsBeforeApprobation, new List<String> {'"Fournisseur"'}); }
        }
        return '';
    }
    
    @AuraEnabled
    public static String CheckFilesByRecordId(Id recordId){
        dbg('🧭 CheckFilesByRecordId start | recordId=' + recordId);
         String message='';
        if(EM002_PurchaseOrder.getRecordByTypeRecordId(recordId).RecordType.DeveloperName == EM002_PurchaseOrder.HORS_CATALOGUE_RECORD_TYPE_DEV_NAME){
            List<ContentVersion> contVerList = DM011_UploadFile.getListDevisById(recordId);
            if( contVerList != null && contVerList.size() == 0 ){ message='Il faut avoir au moins un devis '; }
        }
        if(EM002_PurchaseOrder.getListByIds(new Set<Id>{recordId})[0].Bypass__c == true ){
            List<ContentVersion> contVerList2 = DM011_UploadFile.getListJustificationDerogationById(recordId);
            if( contVerList2 != null && contVerList2.size() == 0 ){
                if(message!='') { message+=' et une justification de dérogation '; } 
                else { message='Il faut avoir au moins une justification de dérogation '; }
            }
        }
        if(message!='') message+='attaché à cette demande d\'achat avant de soumettre pour approbation !';
        return message; 
    }
    
    @AuraEnabled
    public static String checkFieldsValues(Id recordId){
        dbg('🧭 checkFieldsValues start | recordId=' + recordId);
         String message='';
        String objectName = ObjectUtils.getObjectApiNameById(recordId);

        if(objectName.equalsIgnoreCase('PurchaseOrder__c')){
            List<PurchaseOrder__c> poLst = (List<PurchaseOrder__c>) ObjectUtils.getRecordById('PurchaseOrder__c', 'Id,RecordTypeId,TECH_CountCodeAsset__c,AssetCode__c,AssetCode__r.statut__c', new Set<Id>{recordId});
            if(poLst != null && poLst.size()>0 && poLst.get(0).RecordTypeId == EM002_PurchaseOrder.RT_WITH_CATALOGUE ){
                if(poLst.get(0).TECH_CountCodeAsset__c != 0){ return Label.ApprovalProcessActionsController_FilledCodeImmoInPO; }
                else if(poLst.get(0).AssetCode__c != null && poLst.get(0).AssetCode__r.statut__c != EM030_AssetCode.STATUS_VALID){ return Label.ApprovalProcessActionsController_NonValidatedImmo; }
            }
        }
        return message; 
    } 

    @AuraEnabled
    public static Decimal getToTalAmountOfTTC(Id recordId ){
        dbg('🧭 getToTalAmountOfTTC start | recordId=' + recordId);
        String sObjectName = getSObjectAPINameFromId(recordId);
        Decimal totalTTc = 0.0;
        if(sObjectName == EM008_Contract.SOBJECT_API_NAME){ totalTTc = EM008_Contract.getTotalAmountTTC(recordId);
        }else if(sObjectName == EM002_PurchaseOrder.SOBJECT_API_NAME){
            // Bypass amount calculation for Entete_D_Une_Demande_D_Achat (no TTC amount on this record type)
            PurchaseOrder__c po = EM002_PurchaseOrder.getRecordByTypeRecordId(recordId);
            if(po != null && po.RecordTypeId == EM002_PurchaseOrder.ENTETE_DEMANDE_ACHAT_RECORD_TYPE_DEV_NAME){
                dbg('⏩ bypass TTC amount for ' + EM002_PurchaseOrder.ENTETE_DEMANDE_ACHAT_RECORD_TYPE_DEV_NAME + ' record type');
            }else{
                totalTTc = EM002_PurchaseOrder.getTotalAmountTTC(recordId);
            }
        }else if(sObjectName == EM006_Reception.SOBJECT_API_NAME){ totalTTc = EM006_Reception.getTotalAmountTTC(recordId);
        }else if(sObjectName == EM012_Invoice.SOBJECT_API_NAME){ totalTTc = EM012_Invoice.getTotalAmountTTC(recordId); }
        dbg('💰 totalTTc=' + totalTTc);
        return totalTTc;   
    }
    
    @AuraEnabled
    public static PurchaseOrder__c  getPurchaseOrderRecordTypeById(Id recordId ){
        dbg('🧭 getPurchaseOrderRecordTypeById start | recordId=' + recordId);
        return EM002_PurchaseOrder.getRecordByTypeRecordId(recordId);
    }

    @AuraEnabled
    public static String getUserByCountry(){
        dbg('🧭 getUserByCountry start');
        Id UserId = UserInfo.getUserId();
        List<User> user =EM010_User.getListByIds(new Set<Id>{userId});
        User u =user[0];
        return u.country__c;
    }

    @AuraEnabled
    public static Boolean checkAmountBCRelatedToInvoices(Id recordId){
            dbg('🧭 checkAmountBCRelatedToInvoices start | recordId=' + recordId);
            List<Invoice__c> invLst = (List<Invoice__c>) ObjectUtils.getRecordById('Invoice__c', 'Id,OrderForm__c,TotalAmountTTC__c,OrderForm__r.TotalCostTTC__c', new Set<Id>{recordId});
            if(invLst != null && invLst.size() > 0 ){
                Invoice__c inv = invLst.get(0);
                if(inv.OrderForm__c != null){
                    Decimal sumOfMontantTTC = inv.TotalAmountTTC__c;
                    for(Invoice__c relatedInv : EM012_Invoice.getFiltredInvoicesOfBC(new Set<Id>{inv.OrderForm__c}) ){
                        sumOfMontantTTC += relatedInv.TotalAmountTTC__c;
                    }
                    if(sumOfMontantTTC != inv.TotalAmountTTC__c && inv.OrderForm__r.TotalCostTTC__c < sumOfMontantTTC){
                        dbg('⛔ amount exceeds order form total');
                        return false;
                    }
                }
            }
        return true;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getBudgetDetails(Id recordId) {
        dbg('🧭 getBudgetDetails start | recordId=' + recordId);
        String statusField = ObjectUtils.getStatusFieldApiName('Budget__c');
        String query = 'SELECT Name, Version__c, ' + statusField + ', CreatedDate, CreatedBy.Name FROM Budget__c WHERE Id = :recordId LIMIT 1';
        
        Budget__c budget = Database.query(query);
        Map<String, Object> result = new Map<String, Object>();
        result.put('budget', budget);
        result.put('statusValue', (String)budget.get(statusField)); 
        result.put('formattedDate', budget.CreatedDate.format('dd/MM/yyyy HH:mm'));
        return result;
    }
    @AuraEnabled
    public static Id createNewBudgetRevision(Id budgetId) {
        dbg('🧭 createNewBudgetRevision start | budgetId=' + budgetId);
        String statusField = ObjectUtils.getStatusFieldApiName('Budget__c');
        
        // 1. Récupérer les infos du record actuel
        Budget__c currentB = [SELECT Id, Parent_Budget__c, BudgetStatus__c FROM Budget__c WHERE Id = :budgetId LIMIT 1];
        
        // 2. Identifier la racine (v0) pour scanner toute la famille
        Id rootId = (currentB.Parent_Budget__c != null) ? currentB.Parent_Budget__c : currentB.Id;

        // 3. Vérifier s'il y a déjà une révision "En cours" (ni Validée, ni Archivée)
        // On cherche tout record de la famille qui bloque le flux
        List<Budget__c> pendingVersions = Database.query(
            'SELECT Id, Name, Version__c FROM Budget__c ' +
            'WHERE (Id = :rootId OR Parent_Budget__c = :rootId) ' +
            'AND ' + statusField + ' NOT IN (\'Validé(e)\', \'Archivé\') ' +
            'LIMIT 1'
        );

        if(!pendingVersions.isEmpty()) {
            dbg('⛔ pending revision exists | budgetId=' + pendingVersions[0].Id);
            throw new AuraHandledException(
                'Action impossible : La révision ' + pendingVersions[0].Name + 
                ' (v' + pendingVersions[0].Version__c + ') est déjà en cours de modification ou de validation. ' +
                'Veuillez terminer ou supprimer la révision existante avant d\'en créer une nouvelle.'
            );
        }

        // 4. Sécurité supplémentaire : On ne révise que ce qui est Validé
        if(currentB.get(statusField) != 'Validé(e)') {
            dbg('⛔ budget not validated');
            throw new AuraHandledException('Seul un budget au statut "Validé(e)" peut faire l\'objet d\'une nouvelle révision.');
        }

        try {
            dbg('✅ creating revision');
            return BudgetVersioningService.createRevision(budgetId);
        } catch (Exception e) {
            dbg('💥 createNewBudgetRevision error | msg=' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
    }
        @AuraEnabled(cacheable=true)
        public static List<Map<String, Object>> getBudgetHistory(Id recordId) {
            dbg('🧭 getBudgetHistory start | recordId=' + recordId);
            List<Map<String, Object>> historyList = new List<Map<String, Object>>();
            String statusField = ObjectUtils.getStatusFieldApiName('Budget__c');

            // 1. Remonter à la racine absolue (le "Grand-Père" v0)
            // On fait une boucle simple pour trouver le record qui n'a plus de parent
            Id absoluteRootId = recordId;
            Boolean rootFound = false;
            
            // On limite à 5 itérations pour la sécurité (on ne s'attend pas à 100 niveaux de parenté)
            for(Integer i=0; i<5; i++) {
                Budget__c temp = [SELECT Id, Parent_Budget__c FROM Budget__c WHERE Id = :absoluteRootId LIMIT 1];
                if(temp.Parent_Budget__c != null) {
                    absoluteRootId = temp.Parent_Budget__c;
                } else {
                    break;
                }
            }

            // 2. Requête : On prend la racine ET tous ceux qui pointent vers elle (Star Schema) 
            // OU qui pointent vers les enfants (Chain Schema)
            // On utilise un Set pour ramasser tout le monde sans doublons
            Set<Id> familyIds = new Set<Id>{absoluteRootId};
            for(Budget__c b : [SELECT Id FROM Budget__c WHERE Parent_Budget__c = :absoluteRootId]) {
                familyIds.add(b.Id);
            }

            // 3. Requête finale pour l'affichage
            String query = 'SELECT Id, Name, Version__c, Parent_Budget__c, ' + statusField + ', CreatedDate, CreatedBy.Name ' +
                        'FROM Budget__c ' +
                        'WHERE Id IN :familyIds ' +
                        'ORDER BY CreatedDate DESC';
            
            List<Budget__c> versions = Database.query(query);

            for(Budget__c b : versions) {
                String statusValue = String.valueOf(b.get(statusField));
                if(statusValue == null) statusValue = '';
                
                Map<String, Object> row = new Map<String, Object>();
                row.put('id', b.Id);
                row.put('parentId', b.Parent_Budget__c);
                row.put('name', b.Name);
                row.put('version', b.Version__c != null ? b.Version__c : '0');
                row.put('status', statusValue);
                row.put('createdBy', b.CreatedBy.Name);
                row.put('createdDate', b.CreatedDate.format('dd/MM/yyyy HH:mm'));

                // Couleurs (Logique ultra-robuste)
                String badgeClass = 'slds-badge ';
                String checkStatus = statusValue.toUpperCase();
                // 1. D'abord le statut intermédiaire (Jaune)
                if(checkStatus.contains('COURS') || checkStatus.contains('VALIDA')) {
                    badgeClass += 'status-yellow'; 
                } 
                // 2. Ensuite le statut final (Vert)
                else if(checkStatus.contains('VALID')) {
                    badgeClass += 'status-green'; 
                } 
                // 3. Puis l'archive (Gris)
                else if(checkStatus.contains('ARCHIV')) {
                    badgeClass += 'status-gray';
                } 
                // 4. Par défaut (Gris clair)
                else {
                    badgeClass += 'status-light';
                }
                
                row.put('badgeClass', badgeClass);
                row.put('rowClass', b.Id == recordId ? 'current-row' : '');
                historyList.add(row);
            }
            return historyList;
        }
        @AuraEnabled
        public static void deleteBudgetVersion(Id recordId) {
            dbg('🧭 deleteBudgetVersion start | recordId=' + recordId);
            String statusField = ObjectUtils.getStatusFieldApiName('Budget__c');
            String query = 'SELECT Id, ' + statusField + ' FROM Budget__c WHERE Id = :recordId LIMIT 1';
            Budget__c b = Database.query(query);
            String status = (String)b.get(statusField);

            // RÉGLE DE SÉCURITÉ : On ne supprime pas ce qui est déjà "officiel"
            if(status == 'Validé(e)' || status == 'Archivé') {
                dbg('⛔ cannot delete budget | status=' + status);
                throw new AuraHandledException('Action interdite : Impossible de supprimer un budget au statut ' + status);
            }

            try {
                dbg('🗑️ deleting budget version');
                delete b;
            } catch (Exception e) {
                dbg('💥 deleteBudgetVersion error | msg=' + e.getMessage());
                throw new AuraHandledException('Erreur lors de la suppression : ' + e.getMessage());
            }
        }
}