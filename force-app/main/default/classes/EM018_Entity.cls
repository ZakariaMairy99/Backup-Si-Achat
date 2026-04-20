/**
* @File Name        :  EM018_Entity
* @Description      :  Entity Manager 018 : Gestion de l'objet Entity__c.
* @Author           :   Team test
* @Group            :  Class
* @Modification Log :
* 1.0                                   Teamtest   Création
* -------------------------------------------------------------------------------------
**/

public with sharing class EM018_Entity {
private static String CLASS_NAME = 'EM018_Entity';

public static Map<String,List<Entity__c>> getMapListByPays(set<String> pays) {
    
    Map<String,List<Entity__c>> mapByEntite = new Map<String,List<Entity__c>>();
    for(Entity__c ent : DM018_Entity.getListByPays(pays)){
        System.debug('mapByEntite '+mapByEntite);
        if (mapByEntite.containsKey(ent.Pays__c) &&  mapByEntite.get(ent.Pays__c) != null) {
            mapByEntite.get(ent.Pays__c).add(ent);
        } else {
            mapByEntite.put( ent.Pays__c ,new List<Entity__c>{ent});
        }
    }
    return mapByEntite;
}

public static List<Entity__c> getListByIds(Set<Id> entityIds){
    PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[entityIds] :' + entityIds);

    List<Entity__c> entityList = DM018_Entity.getListByIds(entityIds);

    PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + entityList);
    return entityList;
}

    
	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description - Obtenir une map des entite avec entite Id en passant les Id des entites
	 */
    public static Map<Id , Entity__c> getMapWithIdByIds(Set<Id> entityIds ){
    Map<Id , Entity__c> entitiesMapWithId  = new Map<Id , Entity__c>(); 
    List<Entity__c> entityList = DM018_Entity.getListByIds(entityIds);
        for(Entity__c ent : entityList){
            entitiesMapWithId.put(ent.Id , ent);
        }
    
    return entitiesMapWithId;
}
    /**
	 * @author D&A TECHNOLOGIES
	 * @date Création
	 * @description - Obtenir une map des entites avec les Id du code Immo
	 */
    public static Map<Id , Entity__c> getMapEntityWithAssetCodeId(List<AssetCode__c> AssetCodeList ){
        Set<Id> entityIds = new Set<Id> () ;
        Map<Id, Entity__c> assetCodeMapWithEntity = new Map<Id, Entity__c>();

        for (AssetCode__c Asset : AssetCodeList) {
            entityIds.add(Asset.Entity__c);
        }

        Map<Id , Entity__c> entitiesMapWithId = getMapWithIdByIds(entityIds);

        for (AssetCode__c Asset : AssetCodeList) {
                assetCodeMapWithEntity.put( Asset.Id, entitiesMapWithId.get(Asset.Entity__c) );
            }

        return assetCodeMapWithEntity;
    }
     /**
	 * @author D&A TECHNOLOGIES
	 * @date CréatioN
	 * @description - Obtenir une map des entites avec les Id du Contrat
	 */
    public static Map<Id , Entity__c> getMapEntityWithContractId(List<Contract__c> ContractList ){
        Set<Id> entityIds = new Set<Id> () ;
        Map<Id, Entity__c> contractMapWithEntity = new Map<Id, Entity__c>();

        for (Contract__c contrat : ContractList) {
            entityIds.add(contrat.Entity__c);
        }

        Map<Id , Entity__c> entitiesMapWithId = getMapWithIdByIds(entityIds);

        for (Contract__c contrat : ContractList) {
                contractMapWithEntity.put( contrat.Id, entitiesMapWithId.get(contrat.Entity__c) );
            }

        return contractMapWithEntity;
    }
     /**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description - Obtenir une map des entites avec les Id du  po
	 */
    public static Map<Id , Entity__c> getMapEntityWithPOId(List<PurchaseOrder__c> poList ){
        Set<Id> entityIds = new Set<Id> () ;
        Map<Id, Entity__c> poMapWithEntity = new Map<Id, Entity__c>();
        Map<Id , Entity__c> entitiesMapWithId  = new Map<Id , Entity__c>(); 


        for (PurchaseOrder__c po : poList) {
            entityIds.add(po.Entity__c);
        }

        List<Entity__c> entityList = DM018_Entity.getListByIds(entityIds , 'Pays__c');
        for(Entity__c ent : entityList){
            entitiesMapWithId.put(ent.Id , ent);
        }
    

        for (PurchaseOrder__c po : poList) {
            poMapWithEntity.put( po.Id, entitiesMapWithId.get(po.Entity__c) );
            }

        return poMapWithEntity;
    }
}