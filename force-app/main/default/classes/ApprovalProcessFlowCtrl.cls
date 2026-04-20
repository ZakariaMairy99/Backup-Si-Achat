/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description ApprovalProcessFlowCtrl is a controller class for ApprovalProcessFlow lightning component
*/
public with sharing class ApprovalProcessFlowCtrl {

    /**
    * @description return Approval steps in  TECH_ApprovalProcessSteps__c field for given recordId
    * @param String :  Id recordId 
    * @return : WR001_GetApprovalMatrix
    */     
    @AuraEnabled
    public static WR001_GetApprovalMatrix getApprovalStepsJson(Id recordId){
        String techApprovalStepJson = ObjectUtils.getApprovalProcessStepsByrecordId(recordId);  
        
        if(String.isEmpty(techApprovalStepJson)) return null;
        return (WR001_GetApprovalMatrix) JSON.deserialize(techApprovalStepJson, WR001_GetApprovalMatrix.class);   
    }
    @AuraEnabled
    public static  User getPhotoUrl(Id iduser ){
        return [select SmallPhotoUrl , Name ,Id from User where Id =: iduser];
    }
    @AuraEnabled
    public static  List<Group> getgroupsId(){
        return [select  Id from group ];
    }
    @AuraEnabled
    public static List<GroupMember> getUserGroupInfo(Id idgroupe){
        return [Select  UserOrGroupId From GroupMember where group.id=: idgroupe ];
    }

}