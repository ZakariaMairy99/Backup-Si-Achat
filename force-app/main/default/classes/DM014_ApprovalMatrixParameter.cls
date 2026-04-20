/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Datas Manager 014 - Gestion des requêtes sur l'objet ApprovalMatrixParameter__c
 */
public with sharing class DM014_ApprovalMatrixParameter {

    private static String CLASS_NAME = 'DM014_ApprovalMatrixParameter';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('ApprovalMatrixParameter__c');

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<ApprovalMatrixParameter__c> getListByUserIds(Set<Id> userdIds) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByUserIds', '[userdIds] :' + userdIds);    
        List<ApprovalMatrixParameter__c> appMatParamsList = new List<ApprovalMatrixParameter__c>();
        if (userdIds != null && userdIds.size() > 0) {
            String soqlQuery = 'SELECT Id ,DelegatedUser__c ,DelegatedGroup__c ,Approval__c '+
                               'FROM ApprovalMatrixParameter__c WHERE Approval__c IN :userdIds';
            appMatParamsList = new List<ApprovalMatrixParameter__c>((List<ApprovalMatrixParameter__c>)Database.query(soqlQuery));
            system.debug('test ---++++++++++++++ ++++ ' + appMatParamsList);
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByUserIds', '[RESULTS] :' + appMatParamsList);
        return appMatParamsList;
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<ApprovalMatrixParameter__c> getListByDelegatedUserIds(Set<Id> userdIds) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByDelegatedUserIds', '[userdIds] :' + userdIds);    
        List<ApprovalMatrixParameter__c> appMatParamsList = new List<ApprovalMatrixParameter__c>();
        if (userdIds != null && userdIds.size() > 0) {
            String soqlQuery = 'SELECT Id ,DelegatedUser__c ,DelegatedGroup__c ,Approval__c '+
                               'FROM ApprovalMatrixParameter__c WHERE DelegatedUser__c IN :userdIds';
            appMatParamsList = new List<ApprovalMatrixParameter__c>((List<ApprovalMatrixParameter__c>)Database.query(soqlQuery));
            system.debug('test ---++++++++++++++ ++++ ' + appMatParamsList);
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListByDelegatedUserIds', '[RESULTS] :' + appMatParamsList);
        return appMatParamsList;
    }


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static AggregateResult[] getMatrixGroupByObject() {
        return [SELECT Object__c FROM ApprovalMatrixParameter__c GROUP BY Object__c] ;
    }
    
    /**
    * @Description      :   This method returns all approvalMatrix params filtered.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   filter      => String filter to apply on list Ex: Name = 'lorem epsom' AND Active__c = true
    * @Return           :   List<ApprovalMatrixParameter__c> filtered list of approvalMatrix params
    **/
    public static List<ApprovalMatrixParameter__c> getAllByFilter(String filter){
        PAD.debugLogBegin(CLASS_NAME, 'getAllByFilter', '[filter] :' + filter);
        
        List<ApprovalMatrixParameter__c> approvalMatrixParams = new List<ApprovalMatrixParameter__c>();

        String fields = ALL_FIELDS;
        fields += ',DelegatedUser__r.Name,Approval__r.Name';
        String soqlQuery = 'SELECT ' + fields + ' FROM ApprovalMatrixParameter__c';
        if(String.isNotEmpty(filter) ){
            soqlQuery += ' WHERE ' + filter;
            system.debug('filter to see whats going on '+filter);
        }
        PAD.debugLogInfo(CLASS_NAME, 'getAllByFilter', soqlQuery.right(300));
        approvalMatrixParams = new List<ApprovalMatrixParameter__c>((List<ApprovalMatrixParameter__c>)Database.query(soqlQuery));
        
        PAD.debugLogEnd(CLASS_NAME, 'getAllByFilter', '[RESULTS] :' + approvalMatrixParams);
        return approvalMatrixParams;
    }

}