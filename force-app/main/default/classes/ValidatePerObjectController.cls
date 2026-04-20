/**
* @File Name        :  ValidatePerObjectController
* @Description      :  Apex controller for lightning component LTNG034_ValidatePerObjectController
* @Author           :  ANISS MBARKI
* @Group            :  Class
* @Modification Log :
* 1.0       			2021-03-26  					ANISS MBARKI   Création
* -------------------------------------------------------------------------------------
**/
public with sharing class ValidatePerObjectController {

    private static String CLASS_NAME = 'ValidatePerObjectController';

    @AuraEnabled
    public static User getLoggedInUser(){
        PAD.debugLogBegin(CLASS_NAME, 'getLoggedInUsersCountry', '');
        
        User loggedInUser;
        try {
            Id loggedInUserId = UserInfo.getUserId();
            List<User> users = EM010_User.getListByIds(new Set<Id> {loggedInUserId});
            if(!users.isEmpty() && users.size() > 0){
                loggedInUser = users[0];
            }
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getLoggedInUsersCountry', '[RESULTS] :' + loggedInUser);
        return loggedInUser;
    }

    @AuraEnabled
    public static Map<Id, SObject> getElementsToValidate(){
        PAD.debugLogBegin(CLASS_NAME, 'getElementsToValidate', '');

        //List of objects that use approval process
        List<String> Objects = ObjectUtils.getPickListValuesIntoList('ApprovalMatrixParameter__c' , 'Object__c');
        Map<Id, SObject> mapObjects = new Map<Id, SObject>();
        
        for (String objectName : Objects ){
            for(SObject obj : ObjectUtils.getObjToBeApprovedRecordsByStatusAndCurrentUser(objectName,EM012_Invoice.STATUS_EN_COURS_VALIDATION) ){
                mapObjects.put((Id)obj.get('Id'),obj);
            }
        }
        
        PAD.debugLogEnd(CLASS_NAME, 'getElementsToValidate', '[RESULTS] :' + mapObjects);
        return mapObjects;
    }
    
}