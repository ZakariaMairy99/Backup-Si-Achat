public class DM005_OrderForm {
    private static String CLASS_NAME = 'DM005_OrderForm';
    
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('OrderForm__c');
    
    
    public static List<OrderForm__c> getListByIds(Set<Id> bcIds) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[bcIds] :' + bcIds);
        
        List<OrderForm__c> bcList = new List<OrderForm__c>();

        if (bcIds != null && bcIds.size() > 0) {
            String fields = ALL_FIELDS;
            fields += ',PurshaseOrder__r.Owner.Email,Provider__r.EmailPrincipale__c, Provider__r.EmailsSecondaires__c,PurshaseOrder__r.Country__c';
            String soqlQuery = 'SELECT ' + fields + ' FROM OrderForm__c WHERE Id IN :bcIds';
            bcList = new List<OrderForm__c>((List<OrderForm__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByPoIds', '[RESULTS] :' + bcList);

        return bcList;
    }

}