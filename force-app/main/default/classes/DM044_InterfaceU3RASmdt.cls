/**
 * @author YAHYA JAMALDINE
 * @date Création 08/12/2024
 * @date Modification
 * @description Data Manager 044 - Gestion des requêtes sur le customMetaData Interface_U3_RAS__mdt
 */
public with sharing class DM044_InterfaceU3RASmdt {

    private static String CLASS_NAME = 'DM044_InterfaceU3RASmdt';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Interface_U3_RAS__mdt');

    /**
     * @author YAHYA JAMALDINE
     * @date Création 08/12/2024
     * @date Modification
     * @description
     */
    public static List<Interface_U3_RAS__mdt> getListByInterfaceName( Set<String> interfaceNames ) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByInterfaceName', '[interfaceNames] :' + interfaceNames);
            
        List<Interface_U3_RAS__mdt> paramList = new List<Interface_U3_RAS__mdt>();
        
        if (interfaceNames != null && interfaceNames.size() > 0) {
            paramList = [SELECT Id,DeveloperName,code_comptable__c,Ras_precentage__c FROM Interface_U3_RAS__mdt WHERE InterfaceName__c IN :interfaceNames];
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByInterfaceName', '[RESULTS] :' + paramList);
        return paramList;
    }
}