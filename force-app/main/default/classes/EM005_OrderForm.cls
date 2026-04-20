public class EM005_OrderForm {

    public final static String STATUS_PARTIALLY_RECEIVED = 'Partiellement Réceptionné';
    public final static String STATUS_RECEIVED = 'Réceptionné';
    public final static String STATUS_PAID = 'Payé';
    public final static String STATUS_SEND = 'Envoyé';
    public final static String RT_BON_COMMANDE_CAISSE = ObjectUtils.recordTypeIdByDevName( 'OrderForm__c', 'BonCommandeCaisse' );
    public final static String RT_BON_COMMANDE = ObjectUtils.recordTypeIdByDevName( 'OrderForm__c', 'BonCommande' );


    public  final static String SOBJECT_API_NAME  = 'OrderForm__c';

    public static List<OrderForm__c> getListByIds(Set<Id> bcIds){
        return DM005_OrderForm.getListByIds(bcIds);
    }
    
    public static map<Id,OrderForm__c> getMapByIds(Set<Id> bcIds){
        map<Id,OrderForm__c> mapById = new map<Id,OrderForm__c>(); 
        list<OrderForm__c> listBC = DM005_OrderForm.getListByIds(bcIds);
        for(OrderForm__c orderF:listBC){
			mapById.put(orderF.Id,orderF);
        }
        return mapById;
    }
}