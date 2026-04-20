/**
* @File Name        :  ApprovalsFlowController
* @Description      :  This class is a controller for Lightning Component LTNG_ApprovalsFlow.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
public with sharing class ApprovalsFlowController {

    @AuraEnabled(cacheable=true)
    public static Map<Id, SObject> getUsersbyIds(List<String> usersId){
        try{
            //Convert List<String> to Set<Id> : AuraEnabled methods do not support parameter type of Set<Id>
            Set<Id> userIds = new Set<Id>();
            for (String id : usersId) {
                userIds.add(id);
            }
            return EM010_User.getMapByIds(userIds);            
        }catch(Exception ex){
            throw new AuraHandledException(ex.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<User> getGroupMembersById(String grpId){
        try{
            return EM010_User.getListByGroupId(grpId);
        }catch(Exception ex){
            throw new AuraHandledException(ex.getMessage());
        }
    }
}