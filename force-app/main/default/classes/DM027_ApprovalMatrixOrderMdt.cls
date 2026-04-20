/**
* @File Name        :  DM027_ApprovalMatrixOrderMdt
* @Description      :  Data Manager 027 : Gestion des requêtes sur la custom metaData type Approval_Matrix_Order__mdt.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Data Manager
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public class DM027_ApprovalMatrixOrderMdt {
	private static String CLASS_NAME = 'DM027_ApprovalMatrixOrderMdt';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Approval_Matrix_Order__mdt');
    
    /**
    * @Description      :   This method returns all approval matrix order meta data filtered.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   filter      => String filter to apply on list Ex: Name = 'lorem epsom' AND Active__c = true
    * @Return           :   List<Invoice__c> filtered list of invoices
    **/
    public static List<Approval_Matrix_Order__mdt> getAllByFilter(String filter){
        PAD.debugLogBegin(CLASS_NAME, 'getAllByFilter', '[filter] :' + filter);
        
        List<Approval_Matrix_Order__mdt> approvalOrder = new List<Approval_Matrix_Order__mdt>();

        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM Approval_Matrix_Order__mdt';
        if(String.isNotEmpty(filter) ){
            soqlQuery += ' WHERE ' + filter;
        }
        soqlQuery += ' order by Order__c';
        approvalOrder = new List<Approval_Matrix_Order__mdt>((List<Approval_Matrix_Order__mdt>)Database.query(soqlQuery));
        
        PAD.debugLogEnd(CLASS_NAME, 'getAllByFilter', '[RESULTS] :' + approvalOrder);
        return approvalOrder;
    }
}