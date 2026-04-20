public with sharing class EM006_Reception {
    public final static String SOBJECT_API_NAME = 'Reception__c';

    public final static String RT_ByQuantity = ObjectUtils.recordTypeIdByDevName( 'Reception__c', 'ParQuantity' );
    public final static String RT_ByAmount = ObjectUtils.recordTypeIdByDevName( 'Reception__c', 'ParMontant' );
    public final static String STATUS_VALIDE = 'Validé(e)';
    public final static String STATUS_BEING_CREATED = 'En cours de création';
    public final static String STATUS_REJECTED = 'Rejeté(e)';
    public final static String STATUS_BEING_VALIDATED = 'En cours de validation';


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Map<Id, List<Reception__c>> getMapByPoIds(Set<Id> poIds) {
        Map<Id, List<Reception__c>> mapByPoId = new Map<Id, List<Reception__c>>();
        List<Reception__c> listRecps = DM006_Reception.getListByPoIds(poIds);
        for (Reception__c recp : listRecps) {
            if (mapByPoId.get(recp.PurchaseOrder__c) != null) {
                mapByPoId.get(recp.PurchaseOrder__c).add(recp);
            } else {
                mapByPoId.put( recp.PurchaseOrder__c,new List<Reception__c>{ recp } );
            }
        }
        return mapByPoId;
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Map<Id, List<Reception__c>> getMapByOfIds(Set<Id> ofIds) {
        Map<Id, List<Reception__c>> mapByOfId = new Map<Id, List<Reception__c>>();
        List<Reception__c> listRecps = DM006_Reception.getListByOfIds(ofIds);
        for (Reception__c recp : listRecps) {
            if (mapByOfId.get(recp.OrderForm__c) != null) {
                mapByOfId.get(recp.OrderForm__c).add(recp);
            } else {
                mapByOfId.put( recp.OrderForm__c,new List<Reception__c>{ recp } );
            }
        }
        return mapByOfId;
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Reception__c> getListByOfIds(Set<Id> ofIds) {
        return DM006_Reception.getListByOfIds(ofIds);
    }
    
    public static List<Reception__c> getListByIds(Set<Id> ids) {
        return DM006_Reception.getListByIds(ids);
    }

    public static List<Reception__c> getListByOfIdsByFilter(Set<Id> ofIds, String filter) {
        return DM006_Reception.getListByOfIdsByFilter(ofIds, filter);
    }
    /**
	* @description c'est la méthode qui déclenche la notification 
	* @author D&A TECHNOLOGIES | 09-09-2020 
	* @param sObjectApiName 
	* @return String 
	**/
	public static String getNotifactionAction(String sObjectApiName){
		return DM006_Reception.getNotifactionAction(sObjectApiName);
    }
    
            /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification 
    * @description get total amount of ttc 
    */
    public static Decimal getTotalAmountTTC(Id recordId){
        return DM006_Reception.getTotalAmountTTC(recordId);
    }

    //used in testClass
    public static List<Reception__c> getRecordsByFilter(String fields , String filter) {
        return DM006_Reception.getRecordsByFilter(fields , filter);
    }
}