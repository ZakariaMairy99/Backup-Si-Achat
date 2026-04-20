/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description
 */
public class SM033_ManageRecordsToValidate {
    public final static String STATUS_EN_COURS_VALIDATION = 'En cours de validation';
    private final static String APPROVALMATRIX_API_NAME        = 'ApprovalMatrixParameter__c';
    private final static String OBJECT_FIELD_API_NAME        = 'Object__c';
     @AuraEnabled
public static List<sObject>  getRecords() {
     List<String> Objects = ObjectUtils.getPickListValuesIntoList(APPROVALMATRIX_API_NAME , OBJECT_FIELD_API_NAME);
        List<sObject> PendingApprovalRecords = new List<sObject>();
        for (String objectName : Objects ){
       
            PendingApprovalRecords.addAll(DM000_sObjectDescriber.getPendingApprovalObjectRecordsByCurrentUserId(objectName, STATUS_EN_COURS_VALIDATION));
        
        }
    return PendingApprovalRecords;
}

}