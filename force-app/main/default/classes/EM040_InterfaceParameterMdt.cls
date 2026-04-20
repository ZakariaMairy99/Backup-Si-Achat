/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 040 - Gestion de customMetaData InterfaceParameter__mdt
 */
public with sharing class EM040_InterfaceParameterMdt {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Map<String,String> getMapByInterfaceName( Set<String> interfaceNames ) {
        Map<String,String> mapValueByFieldName = new Map<String,String>();
        
        for( InterfaceParameter__mdt param : DM040_InterfaceParameterMdt.getListByInterfaceName(interfaceNames) ){
            mapValueByFieldName.put(param.FieldName__c,param.FieldValue__c);
        }

        return mapValueByFieldName;
    }
}