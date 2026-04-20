/**
 * @File Name        :  SM030_TechnicalPaymentTriggerHandler
 * @Description      :  Service manager 030 (Handler) for TechnicalPayment trigger.
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Class
 * @Modification Log :
 * 1.0       			
 * -------------------------------------------------------------------------------------
 **/
public with sharing class SM030_TechnicalPaymentTriggerHandler {

    private final static String CLASS_NAME = 'SM030_TechnicalPaymentTriggerHandler';
    
    /**
     * @Description      :   global function for before insert trigger of TechnicalPayment.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   newPL	=> new TechnicalPayments
     * @Return           :   void
     * @Modification Log :
     * -------------------------------------------------------------------------------------
     **/
    public static void handleBeforeInsert(list<TechnicalPayment__c> newTPs){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforeInsert', '[newTPs] :' + newTPs);

        List<User> currentUser = (List<User>)ObjectUtils.getRecordById('User', 'Id,OrderingDirectorate__c', new Set<Id>{UserInfo.getUserId()});
        if(currentUser != null && currentUser.size() > 0 && currentUser.get(0).OrderingDirectorate__c != null){
            String currentUserDirection = currentUser.get(0).OrderingDirectorate__c;
            for( TechnicalPayment__c newTP : newTPs){
                if(newTP.OrderingDirectorate__c != null && !currentUserDirection.contains(newTP.OrderingDirectorate__c) ){
                    newTP.addError(Label.SM030_DirectionNotAllowedToCreate);
                }
            }
        } 

        PAD.debugLogEnd(CLASS_NAME, 'handleBeforeInsert', '');
    }
}