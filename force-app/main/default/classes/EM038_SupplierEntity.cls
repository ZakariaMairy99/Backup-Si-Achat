/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 038 - Gestion de l'objet SupplierEntity__c
 */
public with sharing class EM038_SupplierEntity {
    private static String CLASS_NAME = 'EM038_SupplierEntity';    

    public static Map<Id,List<SupplierEntity__c>> getMapListSuppEntByAccIds(Set<Id> accIds) {
        
        Map<Id,List<SupplierEntity__c>> mapListSuppEntByAccIds = new Map<Id,List<SupplierEntity__c>>();
        for( SupplierEntity__c entSupp : DM038_SupplierEntity.getListByAccIds(accIds)){
            if (mapListSuppEntByAccIds.get(entSupp.Supplier__c) != null) {
                  mapListSuppEntByAccIds.get(entSupp.Supplier__c).add(entSupp);
            } else {
                  mapListSuppEntByAccIds.put( entSupp.Supplier__c ,new List<SupplierEntity__c>{entSupp});
            }
        }
        return mapListSuppEntByAccIds;
    }
}