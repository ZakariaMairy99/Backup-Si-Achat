/**
 * @author D&A TECHNOLOGIES
 * @date Création µ
 * @date Modification
 * @description Entity Manager 014 - Gestion de l'objet ApprovalMatrixParameter__c
 */
public with sharing class EM014_ApprovalMatrixParameter {
    
    private static String CLASS_NAME = 'DM014_ApprovalMatrixParameter';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Map<Id, list<ApprovalMatrixParameter__c>> getMapByUserId( Set<Id> userdIds ) {
        
        Map<Id, list<ApprovalMatrixParameter__c>> mapByUserId = new Map<Id, list<ApprovalMatrixParameter__c>>();
        List<ApprovalMatrixParameter__c> listAppMatParams = DM014_ApprovalMatrixParameter.getListByUserIds( userdIds );
        
        for (ApprovalMatrixParameter__c appMatParam : listAppMatParams) {
            if (mapByUserId.get(appMatParam.Approval__c) != null) {
                mapByUserId.get(appMatParam.Approval__c).add(appMatParam);
            } else {
                mapByUserId.put(appMatParam.Approval__c, new List<ApprovalMatrixParameter__c>{ appMatParam });
            }
        }
        return mapByUserId;
    }
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Map<Id, list<ApprovalMatrixParameter__c>> getMapByDelegatedUserId( Set<Id> userdIds ) {
        
        Map<Id, list<ApprovalMatrixParameter__c>> mapByUserId = new Map<Id, list<ApprovalMatrixParameter__c>>();
        List<ApprovalMatrixParameter__c> listAppMatParams = DM014_ApprovalMatrixParameter.getListByDelegatedUserIds( userdIds );
        
        for (ApprovalMatrixParameter__c appMatParam : listAppMatParams) {
            if (mapByUserId.get(appMatParam.DelegatedUser__c) != null) {
                mapByUserId.get(appMatParam.DelegatedUser__c).add(appMatParam);
            } else {
                mapByUserId.put(appMatParam.DelegatedUser__c, new List<ApprovalMatrixParameter__c>{ appMatParam });
            }
        }
        return mapByUserId;
    }
    
    
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static AggregateResult[] getMatrixGroupByObject() {
        
        return DM014_ApprovalMatrixParameter.getMatrixGroupByObject();
    }
    
    public static List<ApprovalMatrixParameter__c> getListByObjectAndCountryAndRecordType(String sobjectName, String country, String recordTypeName){
        PAD.debugLogBegin(CLASS_NAME, 'getListByObjectAndCountryAndRecprdType', '[sobjectName] :' + sobjectName + ' [country] :' + country + ' [recordTypeName] :' + recordTypeName);
        
        String filter = 'Object__c = \'' + sobjectName + '\'  and Country__c = \'' + country + '\' and RecordTypeDevelopperName__c = \'' + recordTypeName + '\'';
        
        System.debug('filter that we are going to send '+filter);
        List<ApprovalMatrixParameter__c> approvalMatrixParams = DM014_ApprovalMatrixParameter.getAllByFilter(filter);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByObjectAndCountryAndRecprdType', '[RESULTS] :' + approvalMatrixParams);
        return approvalMatrixParams;
    }
    
    public static List<ApprovalMatrixParameter__c> getListByObjectAndCountry(String sobjectName, String country){
        PAD.debugLogBegin(CLASS_NAME, 'getListByObjectAndCountry', '[sobjectName] :' + sobjectName + ' [country] :' + country);
        
        String filter = 'Object__c = \'' + sobjectName + '\'  and Country__c = \'' + country + '\' and RecordTypeDevelopperName__c = \'\'';
        List<ApprovalMatrixParameter__c> approvalMatrixParams = DM014_ApprovalMatrixParameter.getAllByFilter(filter);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByObjectAndCountry', '[RESULTS] :' + approvalMatrixParams);
        return approvalMatrixParams;
    }
    
}