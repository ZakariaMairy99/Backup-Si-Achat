/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description WR001_GetApprovalMatrixV2 is a wrapper class for Approval Process Matrix
*/
public  with sharing  class WR001_GetApprovalMatrixV2 {
    public final static String STATUS_INITIAL = 'Initiale';//
    public final static String STATUS_APPOUVED = 'Approuvé(e)';
    public final static String STATUS_APPROVED = STATUS_APPOUVED;
    public final static String STATUS_REJECTED = 'Rejeté(e)';
    public final static String STATUS_INPROGRESS = 'En cours';
    
    @AuraEnabled
    public String processStatus {get; set;}  

    @AuraEnabled
    public List<Step> steps {get; set;}
    
    public WR001_GetApprovalMatrixV2(){
        this.processStatus = STATUS_INITIAL;
    }
    public Step getStepByApprovalId(Id approvalId){
        if(steps == null || approvalId == null){
            return null;
        }
        for(Step stp : steps){
            if (stp != null && stp.ApprovalID == String.valueOf(approvalId)){
                return stp;
            }
        }
        return null;
    }
    public Step getInProgressStep(){
        if(steps == null){
            return null;
        }
        for(Step stp : steps){
            if (stp != null && stp.stepStatus == STATUS_INPROGRESS){
                return stp;
            }
        }
        return null;
    }
    public void removeStep(Step stepToRemove){
        if(steps == null || stepToRemove == null){
            return;
        }
        Integer index = steps.indexOf(stepToRemove);
        if(index >= 0){
            steps.remove(index);
        }
    }
    public Step getNextStepElement(Step currentStep){
        if(steps == null || currentStep == null){
            return null;
        }
        Integer index = steps.indexOf(currentStep);
 		System.debug('index : ' + index);
 		System.debug('steps.size() : ' + steps.size());

        if(index >= 0 && steps.size() > index +1){
            return steps[index + 1];
        }
        return null;
        
    }
    public class Step{                
        
        @AuraEnabled public Integer orderStep{get; set;}
        @AuraEnabled public String stepStatus{get; set;}       //(Completed, in progress, Future,rejected)
        @AuraEnabled public String ApprovalName {get; set;}
        @AuraEnabled public String ApprovalID {get; set;}
        @AuraEnabled public Boolean isUser {get; set;}
        @AuraEnabled public Boolean createTask {get; set;}
        @AuraEnabled public Boolean IsObservator {get; set;}
        @AuraEnabled public id createdbyid {get; set;} //(par default null)
        @AuraEnabled public String delegatedApprovalId {get; set;}
        @AuraEnabled public String delegatedApprovalName {get; set;}
        @AuraEnabled public Boolean delegatedIsUser {get; set;}
        @AuraEnabled public String role {get; set;}
        public Step(){
            this.stepStatus = STATUS_INITIAL;
            this.createdbyid = null;
        }
        public void setStepStatus(String stepStatus){
            this.stepStatus = stepStatus;
        }        
    }
}