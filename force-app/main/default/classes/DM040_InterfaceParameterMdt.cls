/**
 * @author D&A TECHNOLOGIES
 * @date Création
 * @date Modification
 * @description Data Manager 040 - Gestion des requêtes sur le customMetaData InterfaceParameter__mdt
 */
public with sharing class DM040_InterfaceParameterMdt {

    private static String CLASS_NAME = 'DM040_InterfaceParameterMdt';
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('InterfaceParameter__mdt');

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<InterfaceParameter__mdt> getListByInterfaceName( Set<String> interfaceNames ) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByInterfaceName', '[interfaceNames] :' + interfaceNames);
            
        List<InterfaceParameter__mdt> paramList = new List<InterfaceParameter__mdt>();
        
        if (interfaceNames != null && interfaceNames.size() > 0) {
            paramList = [SELECT Id,DeveloperName,InterfaceName__c,FieldName__c,FieldValue__c FROM InterfaceParameter__mdt WHERE InterfaceName__c IN :interfaceNames];
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByInterfaceName', '[RESULTS] :' + paramList);
        return paramList;
    }
}