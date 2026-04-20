/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
public without sharing class SM023_ManageManualSharing {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description Provide Editing Access on the record (passed in parameter) to users or grps (passed in parameter) 
     * @param Map<Id,Set<Id>> : key=>l'Id de l'enregistrement , value=> set des ids des 'users ou grps' avec les quels on veut partager l'enregistrement
     */
    public static void provideAccess(Map<Id,Set<Id>> mapSetGrantedToIdsByRecordId){
        System.debug('============================= provide Acess Function =============================');
        
        Profile adminProfile = EM028_Profile.getAdminProfile();
        Map<Id,String> mapShareObjApiByRecordId = new Map<Id,String>();
        Map<String,Set<Id>> mapRecordIdsByShareObjApi = new Map<String,Set<Id>>();
        Map<Id,List<sObject>> mapShareRecordByRecordId = new Map<Id,List<sObject>>();
        List<sObject> shareObjectsToInsert = new List<sObject>();
        Set<Id> userIds = new Set<Id>(); 
        Map<Id,User> mapUserByUsrId = new Map<Id,User>();
        Map<String, Schema.SObjectType> tokens = Schema.getGlobalDescribe();
        //cas particulier
        Set<Id> receptionIds = new Set<Id>();

        //check user profiles
        for(Id recordId : mapSetGrantedToIdsByRecordId.keySet()){
            for(Id usrOrGrpId : mapSetGrantedToIdsByRecordId.get(recordId)){
                String sObjectApiName = ObjectUtils.getObjectApiNameById(usrOrgrpId);
                if(sObjectApiName != null && sObjectApiName == 'User'){
                    userIds.add(usrOrgrpId);
                }
            }
        }

        if(userIds.size() > 0){
            mapUserByUsrId = new Map<Id,User>((List<User>)ObjectUtils.getRecordById('User','Id,ProfileId,IsActive',userIds));    
        }

        //get the share object associated with the standard or custom object
        for(Id recordId : mapSetGrantedToIdsByRecordId.keySet()){
            String sObjectApiName = ObjectUtils.getObjectApiNameById(recordId);
            String shareObjApiName;
            /* 
             if standard Object exp Account ===> share object: AccountShare
             if custom object exp 	PurchaseOrder__c ==> share object: PurchaseOrder__Share 
             */
            if( sObjectApiName != null && sObjectApiName.endsWith('__c') ){
                shareObjApiName = sObjectApiName.Substring(0,sObjectApiName.length()-3)+'__Share';
            }else{
                shareObjApiName = sObjectApiName+'Share';
            }

            if(shareObjApiName != null && tokens.containsKey(shareObjApiName) == true){
                mapShareObjApiByRecordId.put(recordId, shareObjApiName);
                if(mapRecordIdsByShareObjApi.get(shareObjApiName) != null){
                    mapRecordIdsByShareObjApi.get(shareObjApiName).add(recordId);
                }else{
                    mapRecordIdsByShareObjApi.put(shareObjApiName,new Set<Id>{recordId});
                }
            }

            //cas particulier objet reception__c ==> controlled By Parent (DA)
            if(sObjectApiName != null && sObjectApiName == 'Reception__c'){
                receptionIds.add(recordId);
            }
        }

        if(mapRecordIdsByShareObjApi.size() > 0){
            for(String shareObj : mapRecordIdsByShareObjApi.keySet()){
                if(shareObj.endsWith('__Share')){
                    mapShareRecordByRecordId = ObjectUtils.getMapShareRecordByParentId(shareObj,'Id,ParentId,UserOrGroupId,AccessLevel',mapRecordIdsByShareObjApi.get(shareObj) );
                }else {
                    String objApi = shareObj.Substring(0,shareObj.length()-5);//exp : AccountShare ==> Account
                    mapShareRecordByRecordId = ObjectUtils.getMapShareRecordByParentId(shareObj,'Id,'+objApi+'Id,UserOrGroupId,'+objApi+'AccessLevel',mapRecordIdsByShareObjApi.get(shareObj) );
                }
            }
        }

        for(Id recordId : mapSetGrantedToIdsByRecordId.keySet()){
            String shareObjApiName = mapShareObjApiByRecordId.get(recordId);
            if(shareObjApiName != null){
                for(Id usrOrGrpId : mapSetGrantedToIdsByRecordId.get(recordId)){

                    if( adminProfile != null && mapUserByUsrId != null && mapUserByUsrId.get(usrOrGrpId) != null &&
                        (mapUserByUsrId.get(usrOrGrpId).IsActive == false || mapUserByUsrId.get(usrOrGrpId).ProfileId == adminProfile.Id) )
                    {continue;}

                    //check if access != 'Edit' and != 'All'
                    if( !checkAcess(shareObjApiName,recordId,usrOrGrpId,mapShareRecordByRecordId) ){continue;}

                    sObject obj = tokens.get(shareObjApiName).newSObject();
                    if(shareObjApiName.endsWith('__Share')){
                        // Set the ID of record being shared.
                        obj.put('ParentId',recordId);
                        // Set the access level.
                        obj.put('AccessLevel','Edit');
                    }else{
                        String objApi = shareObjApiName.Substring(0,shareObjApiName.length()-5);//exp : AccountShare ==> Account
                        obj.put(objApi+'Id',recordId);//exp : AccountId
                        obj.put(objApi+'AccessLevel','Edit');//exp : AccountAccessLevel
                        if(objApi == 'Account'){
                            //REQUIRED_FIELD 'OpportunityAccessLevel' if it's Account Object  
                            obj.put('OpportunityAccessLevel','Edit');
                        }
                    }
                    // Set the ID of user or group being granted access.
                    obj.put('UserOrGroupId',usrOrGrpId);

                    shareObjectsToInsert.add(obj);       
                }
            }
        }

        //cas particulier objet reception__c ==> controlled By Parent (PurchaseOrder "private")
        if(receptionIds.size() > 0){ 
            List<Reception__c> recpList = (List<Reception__c>)ObjectUtils.getRecordById('Reception__c', 'Id,PurchaseOrder__c', receptionIds);
            Set<Id> poIds = new Set<Id>();
            for(Reception__c recp : recpList ){
                poIds.add(recp.PurchaseOrder__c);
            }
            Map<Id,List<sObject>> mapSharePoByRecordId = ObjectUtils.getMapShareRecordByParentId('PurchaseOrder__Share','Id,ParentId,UserOrGroupId,AccessLevel',poIds );
            for(Reception__c recp : recpList ){
                for(Id usrOrGrpId : mapSetGrantedToIdsByRecordId.get(recp.Id)){
                    if( adminProfile != null && mapUserByUsrId != null && mapUserByUsrId.get(usrOrGrpId) != null &&
                        (mapUserByUsrId.get(usrOrGrpId).IsActive == false || mapUserByUsrId.get(usrOrGrpId).ProfileId == adminProfile.Id) )
                    {continue;}

                    //check if access != 'Edit' and != 'All'
                    if( !checkAcess('PurchaseOrder__Share',recp.PurchaseOrder__c,usrOrGrpId,mapSharePoByRecordId) ){continue;}

                    PurchaseOrder__Share pOShare = new PurchaseOrder__Share();
                    pOShare.ParentId = recp.PurchaseOrder__c;
                    pOShare.UserOrGroupId = usrOrGrpId;
                    pOShare.AccessLevel = 'Edit';
                    shareObjectsToInsert.add(pOShare);
                }
            }
        }

        if( shareObjectsToInsert.size() > 0 ){
            Database.SaveResult[] results = Database.insert(shareObjectsToInsert,false);
            for (Database.SaveResult sr : results) {
                if (sr.isSuccess()) {
                    // Operation was successful, so get the ID of the record that was processed
                    System.debug('Successfully inserted objShare Id: ' + sr.getId());
                } else {
                    // Operation failed, so get all errors
                    for(Database.Error err : sr.getErrors()) {
                        System.debug('The following error has occurred.');
                        System.debug(err.getStatusCode() + ': ' + err.getMessage());
                    }
                }
            }  
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Boolean checkAcess(String shareObj , Id recordId ,Id usrOrGrpId,Map<Id,List<sObject>> mapShareRecordByRecordId){
        if(mapShareRecordByRecordId != null && mapShareRecordByRecordId.size() > 0 && mapShareRecordByRecordId.get(recordId) != null ){
            for(sObject obj : mapShareRecordByRecordId.get(recordId)){
                if(shareObj.endsWith('__Share')){
                    if(obj.get('UserOrGroupId') == usrOrGrpId && (obj.get('AccessLevel') == 'Edit' || obj.get('AccessLevel') == 'All') ){
                        return false;
                    }
                }else {
                    String objApi = shareObj.Substring(0,shareObj.length()-5);//exp : AccountShare ==> Account
                    if(obj.get('UserOrGroupId') == usrOrGrpId && (obj.get(objApi+'AccessLevel') == 'Edit' || obj.get(objApi+'AccessLevel') == 'All') ){
                        return false;
                    }
                }
            }
        }
        return true;
    }
}