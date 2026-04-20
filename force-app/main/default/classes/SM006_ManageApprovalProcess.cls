/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
public with sharing class SM006_ManageApprovalProcess {

    public final static String MODIFICATION_APPROBATEUR_LABEL = Label.SM006_ModificationApprobateurLabel;
    public final static String MODIFICATION_APPROBATEUR_COMMENT = Label.SM006_ModificationApprobateurComment;
    public final static String DELETE_APPROBATEUR_COMMENT = Label.SM006_DeleteApprobateurComment;

    public static void mainMethode(List<Absence__c> absenceList){
        try{
            manageApprovalProcess(absenceList);
        }catch (Exception e){ 
            //erreur global dans tt le SCOPE (batch)... 
            List<WR002_GetSfdcError> lstSfdcList = new List<WR002_GetSfdcError>(); 
            for(Absence__c abs : absenceList){
                WR002_GetSfdcError err = new WR002_GetSfdcError();
                err.recordId = abs.Id;
                err.action='Manage Approval Process (Batch)';
                err.className = 'SM006_ManageApprovalProcess';
                err.msgError = ' Une erreur s\'est produite: '+ e.getLineNumber() + ' : ' + e.getMessage();
                lstSfdcList.add(err);
            }
            SM011_ManageError.createErrorRecord(lstSfdcList);
        }
    }
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static void manageApprovalProcess( List<Absence__c> absenceList ){
        List<Absence__c> absenceInProgressList = new List<Absence__c>();
        List<Absence__c> absenceClosedList = new List<Absence__c>();

        if (absenceList != null && absenceList.size() > 0) {
            for(Absence__c absence : absenceList ){
                if( absence.StartDate__c == System.TODAY() ){
                    absenceInProgressList.add(absence);
                }
                if( (absence.EndDate__c + 1) == System.TODAY()){
                    absenceClosedList.add(absence);
                }
            }

            if(absenceInProgressList.size() > 0){
                delegationProcess(absenceInProgressList,false);
                delegationProcessInApprovalStepsJson(absenceInProgressList,false);
            }
            
            if(absenceClosedList.size() > 0){
                delegationProcess(absenceClosedList,true);
                delegationProcessInApprovalStepsJson(absenceClosedList,true);
            }  
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création
     * @date Modification 
     * @description
     * @param Set<Absence__c> absenceList: list des absences
     * @param Boolean isRemoved : false=>addDelegation true=> removeDelegation
     */
    public static void delegationProcess(List<Absence__c> absenceList ,Boolean isRemoved ) {
        List<ApprovalMatrixParameter__c> appMatParamsToUpdate = new List<ApprovalMatrixParameter__c>();
        List<ApprovalMatrixParameter__c> appMatParamsAlreadyDelegatedToUpdate = new List<ApprovalMatrixParameter__c>();
        Set<Id> userdIds = new Set<Id>();

        if (absenceList!=null && absenceList.size() > 0) {
            for(Absence__c absence : absenceList ) {
                userdIds.add(absence.User__c);
            }

            Map<Id,List<ApprovalMatrixParameter__c>> mapListAppMatrixParamsByUserId = EM014_ApprovalMatrixParameter.getMapByUserId(userdIds);
            Map<Id,List<ApprovalMatrixParameter__c>> mapListAppMatrixParamsByDelegatedUserId = EM014_ApprovalMatrixParameter.getMapByDelegatedUserId(userdIds);
            for(Absence__c absence : absenceList){
                if(mapListAppMatrixParamsByUserId.get(absence.User__c) != null ){
                    for(ApprovalMatrixParameter__c appMatParam : mapListAppMatrixParamsByUserId.get(absence.User__c) ) {
                        if(isRemoved == false){
                            if(absence.IsUser__c == true){
                                appMatParam.DelegatedUser__c = absence.DelegatedUser__c;//id de user
                                appMatParam.DelegatedGroup__c = null;
                            }else{
                                appMatParam.DelegatedGroup__c = absence.DelegatedGroup__c;//name de grp
                                appMatParam.DelegatedUser__c = null;
                            }
                        }else{
                            appMatParam.DelegatedUser__c = null;
                            appMatParam.DelegatedGroup__c = null;
                        }

                        appMatParamsToUpdate.add(appMatParam);
                    }
                }
                //handle case of a delegated has another delegated In This Day
                if(isRemoved == false && mapListAppMatrixParamsByDelegatedUserId.get(absence.User__c) != null ){
                    for(ApprovalMatrixParameter__c appMatParam : mapListAppMatrixParamsByDelegatedUserId.get(absence.User__c) ) {
                        if(absence.IsUser__c == true){
                            appMatParam.DelegatedUser__c = absence.DelegatedUser__c;//id de user
                            appMatParam.DelegatedGroup__c = null;
                        }else{
                            appMatParam.DelegatedGroup__c = absence.DelegatedGroup__c;//name de grp
                            appMatParam.DelegatedUser__c = null;
                        }
                        appMatParamsAlreadyDelegatedToUpdate.add(appMatParam);
                    }
                }
                //end handling
            }
            if( appMatParamsToUpdate.size() > 0 ){
                update appMatParamsToUpdate;
            }
            if( appMatParamsAlreadyDelegatedToUpdate.size() > 0 ){
                update appMatParamsAlreadyDelegatedToUpdate;
            }
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description
     * @param Set<Absence__c> absenceList: list des absences
     * @param Boolean isRemoved : false=>addDelegationToApprovalStepsJson true=> removeDelegationFromApprovalStepsJson
     */
    public static void delegationProcessInApprovalStepsJson(List<Absence__c> absenceList ,Boolean isRemoved){
        List<sObject> objectsToUpdate = new List<sObject>();
        List<ApprovationHistory__c> approvalHistoriesToInsert = new List<ApprovationHistory__c>();
        Map<Id,Map<Id,Id>> mapOwnerIdMapByWhatId = new Map<Id,Map<Id,Id>>();    
        Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId = new Map<Id,Set<Id>>();      

        for (AggregateResult ar : EM014_ApprovalMatrixParameter.getMatrixGroupByObject())  {//Account,PurchaseOrder__c,Reception__c,Facture__c

            String sObjectName = (String)ar.get('Object__c');

            for(sObject obj : ObjectUtils.getApprovalProcessStepsByStatus(sObjectName,EM001_Account.STATUS_BEING_VALIDATED)){
                String techApprovalStepJson = (String)obj.get('TECH_ApprovalProcessSteps__c');
                Boolean isUpdated = false;
                Id recordId = (Id)obj.get('Id');
                Set<Id> usrOrGrpIds = new Set<Id>();
                if( techApprovalStepJson != null && techApprovalStepJson != '' ){
                    WR001_GetApprovalMatrix wrapper = (WR001_GetApprovalMatrix)JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class); 
                    if( wrapper.processStatus == WR001_GetApprovalMatrix.STATUS_INPROGRESS )
                    {     
                        Map<Id,Id> mapNewOwnerIdByOldOwnerId = new Map<Id,Id>();
                        for (Absence__c absence : absenceList){
                            Id userId = absence.User__c;
                            for( WR001_GetApprovalMatrix.step stp : wrapper.steps ) {
                                
                                //handle case of a delegated has another delegated In This Day
                                if(isRemoved == false && stp.delegatedApprovalId == userId){
                                    stp.delegatedApprovalId = absence.UserIdOrGroupId__c;
                                    stp.delegatedIsUser = absence.IsUser__c;
                                    if(absence.IsUser__c == false){
                                        stp.delegatedApprovalName = absence.DelegatedGroup__c;//nom de grp
                                    }else{
                                        stp.delegatedApprovalName = (absence.DelegatedUser__c == null) ? null : absence.DelegatedUser__r.Name ;
                                    }

                                    //Manage Approvation history
                                    ApprovationHistory__c newApp = newApprovalHistory( MODIFICATION_APPROBATEUR_LABEL,
                                    stp.delegatedApprovalName +' '+ MODIFICATION_APPROBATEUR_COMMENT +' '+ stp.ApprovalName,
                                    sObjectName,
                                    obj.Id);
                                    approvalHistoriesToInsert.add(newApp);
                                    //si il y a un changement dans cette section
                                    isUpdated = true ;

                                    //gestion de task :
                                    if ( stp.stepStatus == WR001_GetApprovalMatrix.STATUS_INPROGRESS ) {
                                        mapNewOwnerIdByOldOwnerId.put(userId,absence.UserIdOrGroupId__c); 
                                    }

                                    //manualSharing handler
                                    usrOrGrpIds.add(stp.delegatedApprovalId);
                                }
                                //end handling      

                                if( stp.ApprovalID == userId && stp.delegatedApprovalId != absence.UserIdOrGroupId__c){

                                    if ( stp.stepStatus == WR001_GetApprovalMatrix.STATUS_INPROGRESS || stp.stepStatus == WR001_GetApprovalMatrix.STATUS_INITIAL ){
                                        if(isRemoved == false){
                                            stp.delegatedApprovalId = absence.UserIdOrGroupId__c;
                                            stp.delegatedIsUser = absence.IsUser__c;
                                            if(absence.IsUser__c == false){
                                                stp.delegatedApprovalName = absence.DelegatedGroup__c;//nom de grp
                                            }else{
                                                stp.delegatedApprovalName = (absence.DelegatedUser__c == null) ? null : absence.DelegatedUser__r.Name ;
                                            }

                                            //Manage Approvation history
                                            ApprovationHistory__c newApp = newApprovalHistory( MODIFICATION_APPROBATEUR_LABEL,
                                                                                               stp.delegatedApprovalName +' '+ MODIFICATION_APPROBATEUR_COMMENT +' '+ stp.ApprovalName,
                                                                                               sObjectName,
                                                                                               obj.Id
                                                                                              ) ;
                                            approvalHistoriesToInsert.add(newApp);
                                            //manualSharing handler
                                            usrOrGrpIds.add(stp.delegatedApprovalId);
                                        }else{
                                            if(stp.delegatedApprovalId != null && stp.delegatedApprovalId != '' ){
                                                
                                                //Manage Approvation history
                                                ApprovationHistory__c newApp = newApprovalHistory( MODIFICATION_APPROBATEUR_LABEL,
                                                                                                   stp.delegatedApprovalName +' '+ DELETE_APPROBATEUR_COMMENT +' '+ stp.ApprovalName,
                                                                                                   sObjectName,
                                                                                                   obj.Id
                                                                                                 ) ;
                                                approvalHistoriesToInsert.add(newApp);
                                            }
                                            stp.delegatedApprovalId = null;
                                            stp.delegatedIsUser = null;
                                            stp.delegatedApprovalName = null;
                                        }
                                        //si il y a un changement dans cette section
                                        isUpdated = true ;
                                    }

                                    //gestion de task :
                                    if ( stp.stepStatus == WR001_GetApprovalMatrix.STATUS_INPROGRESS ) {
                                             
                                        if(isRemoved == false){
                                            // Old OwnerId : userId    
                                            // New OwnerId : absence.UserIdOrGroupId__c
                                            mapNewOwnerIdByOldOwnerId.put(userId,absence.UserIdOrGroupId__c);
                                        }else{
                                            // Old OwnerId : absence.UserIdOrGroupId__c    
                                            // New OwnerId : userId
                                            mapNewOwnerIdByOldOwnerId.put(absence.UserIdOrGroupId__c,userId);
                                        }
                                    }
                                }
                            }
                        }
                        
                        if(isUpdated == true){
                            obj.put('TECH_ApprovalProcessSteps__c',JSON.serialize(wrapper));
                            objectsToUpdate.add(obj);
                        }

                        if(mapNewOwnerIdByOldOwnerId.size() > 0){
                            // WhatId : (Id)obj.get('Id')
                            mapOwnerIdMapByWhatId.put((Id)obj.get('Id'),mapNewOwnerIdByOldOwnerId);
                        }
                    }
                }
                if(usrOrGrpIds.size()>0){
                    mapSetGrantedToIdsByRecordId.put(recordId,usrOrGrpIds);
                }
            }
        }

        if( objectsToUpdate.size() > 0 ){
            ObjectUtils.updateByPassingValidation(objectsToUpdate);
        }

        //added : gestion de Task
        if(mapOwnerIdMapByWhatId.size() > 0){
            manageTask(mapOwnerIdMapByWhatId,isRemoved);
        }

        //added : manage approval histories
        if(approvalHistoriesToInsert.size() > 0){
            insert approvalHistoriesToInsert ;
        } 

        //added : Provide Editing Access Manually
        if(mapSetGrantedToIdsByRecordId.size() > 0){
            SM023_ManageManualSharing.provideAccess(mapSetGrantedToIdsByRecordId);
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static void manageTask(Map<Id,Map<Id,Id>> mapOwnerIdMapByWhatId , Boolean isRemoved){
        List<Task> lstTaskToUpdate = new List<Task>();
        Set<Id> allWhatIdsSet = new Set<Id>();
        Set<Id> allOldOwnerIdsSet = new Set<Id>();

        if(mapOwnerIdMapByWhatId.size() > 0){
            allWhatIdsSet = mapOwnerIdMapByWhatId.keySet();

            for(Id whatId : mapOwnerIdMapByWhatId.keySet()){
                if( mapOwnerIdMapByWhatId.get(whatId).keySet().size() > 0 ){
                    allOldOwnerIdsSet.addAll(mapOwnerIdMapByWhatId.get(whatId).keySet());
                }
            }
        }
        
        for( Task tsk : EM019_Task.getListByFilters(allWhatIdsSet, allOldOwnerIdsSet, EM019_Task.STATUS_OPEN) ) {
            if( mapOwnerIdMapByWhatId.get(tsk.WhatId) != null ){
                Id newOwnerId = mapOwnerIdMapByWhatId.get(tsk.WhatId).get(tsk.OwnerId);
                String ownerObjApi = ObjectUtils.getObjectApiNameById(newOwnerId);
                if( newOwnerId != null && ownerObjApi.equalsIgnoreCase('User') ){ 
                    //cas de changer l'origine ownerId
                    if(isRemoved == false){ 
                        tsk.TECH_OriginalAssignedTo__c = tsk.OwnerId ;
                    }
                    //cas de recuperer l'origine ownerId
                    if( (isRemoved == true) && (tsk.TECH_OriginalAssignedTo__c != null) && (tsk.TECH_OriginalAssignedTo__c != '') ){
                        tsk.TECH_OriginalAssignedTo__c = null ;
                    }

                    tsk.OwnerId = newOwnerId;
                    lstTaskToUpdate.add(tsk);
                } 
            }
        }

        if(lstTaskToUpdate != null && lstTaskToUpdate.size()>0){
            update lstTaskToUpdate;
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    @TestVisible
    private static ApprovationHistory__c newApprovalHistory( String action,String comment,String fieldLookUp,Id recordParentId){
        ApprovationHistory__c newApp = new ApprovationHistory__c();
        newApp.Action__c = action;
        newApp.Comment__c = comment;
        newApp.ActionDate__c = datetime.now();
        newApp.User__c = UserInfo.getUserId();//qst : ?celui qui execute le batch...
        if(fieldLookUp.equalsIgnoreCase('Account')){
            newApp.put('Provider__c',recordParentId);
        }else{
            newApp.put(fieldLookUp,recordParentId);
        }

        return newApp;
    }    
}