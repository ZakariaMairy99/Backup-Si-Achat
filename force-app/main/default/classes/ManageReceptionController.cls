public class ManageReceptionController {
    
    public final static String STATUS_ENCOURS_CREATION='En cours de création';
    public final static String STATUS_ENCOURS_VALIDATION='En cours de validation';
    
    @AuraEnabled
    public static Id getReception(id recordId,Date receptionDate,Boolean receptionClose) {
        Id result = null;
        try{
           	PAD.bypassUpdatePermission = true;
            result = CreateReceptionService.createReception(recordId,receptionDate,receptionClose);
            PAD.bypassUpdatePermission = false;
        }catch(Exception e){
            System.debug(e.getLineNumber() + ' : ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
    
    
    @AuraEnabled
    public static Boolean checkOFReceptions(Id recordId) {
        Integer i = 0;
        for(Reception__c recp : EM006_Reception.getListByOfIds(new Set<Id>{recordId})){
            if(recp.Status__c == STATUS_ENCOURS_CREATION || recp.Status__c == STATUS_ENCOURS_VALIDATION ){
                i++;
            }
        }
        
        if( i > 0 ){
            return true;
        }
        return false;
    }
    
    
}