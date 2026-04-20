public with sharing class ObjectLabelHelper {
    @AuraEnabled(cacheable=true)
    public static String getObjectLabel(String objectApiName) {
        DescribeSObjectResult describe = Schema.getGlobalDescribe().get(objectApiName).getDescribe();
        return describe.getLabel();
    }
}