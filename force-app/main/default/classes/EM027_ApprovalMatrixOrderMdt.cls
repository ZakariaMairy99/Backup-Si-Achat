/**
* @File Name        :  EM027_ApprovalMatrixOrderMdt
* @Description      :  Entity Manager 027 : Gestion de la custom metaData type Approval_Matrix_Order__mdt.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Entity Manager
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public class EM027_ApprovalMatrixOrderMdt {
	private static String CLASS_NAME = 'EM027_ApprovalMatrixOrderMdt';
    
    public static List<Approval_Matrix_Order__mdt> getListByObjectAndRecordType(String sobjectName, String recordTypeName, String country){
        PAD.debugLogBegin(CLASS_NAME, 'getListByObjectAndRecordType', '[sobjectName] :' + sobjectName + ' [recordTypeName] :' + recordTypeName);
        
        String filter = 'object__c = \'' + sobjectName + '\'  and country__c = \'' + country + '\'  and recordTypeName__c = \'' + recordTypeName + '\'';
        List<Approval_Matrix_Order__mdt> approvalOrder = DM027_ApprovalMatrixOrderMdt.getAllByFilter(filter);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByObjectAndRecordType', '[RESULTS] :' + approvalOrder);
        return approvalOrder;
    }
    
    public static List<Approval_Matrix_Order__mdt> getListByObject(String sobjectName, String country){
        PAD.debugLogBegin(CLASS_NAME, 'getListByObject', '[sobjectName] :' + sobjectName);
        
        String filter = 'object__c = \'' + sobjectName + '\' and country__c = \'' + country + '\' and recordTypeName__c = \'\' ';
        List<Approval_Matrix_Order__mdt> approvalOrder = DM027_ApprovalMatrixOrderMdt.getAllByFilter(filter);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByObject', '[RESULTS] :' + approvalOrder);
        return approvalOrder;
    }
}