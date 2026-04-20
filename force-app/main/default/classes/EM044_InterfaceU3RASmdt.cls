/**
 * @author Yahya Jamaldine
 * @date Création 12/08/2020
 * @date Modification
 * @description Entite Manager 044 - Gestion de customMetaData Interface_U3_RAS__mdt
 */
public with sharing class EM044_InterfaceU3RASmdt {
    
    public static Map<String,Interface_U3_RAS__mdt> getMapByInterfaceName( Set<String> interfaceNames ) {
        Map<String,Interface_U3_RAS__mdt> mapValueByFieldName = new Map<String,Interface_U3_RAS__mdt>();
        
        for( Interface_U3_RAS__mdt param : DM044_InterfaceU3RASmdt.getListByInterfaceName(interfaceNames) ){
            mapValueByFieldName.put(param.DeveloperName,param);
        }

        return mapValueByFieldName;
    }
}