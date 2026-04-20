/**
 * @File Name        :  SM009_ReceptionLineTriggerHandler
 * @Description      :  Service manager 009 (Handler) for Reception line trigger.
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Class
 * @Modification Log :
 * 1.0       			  		D&A TECHNOLOGIES
 * -------------------------------------------------------------------------------------
 **/
public with sharing class SM028_ReceptionLineTriggerHandler {

    private final static String CLASS_NAME = 'SM028_ReceptionLineTriggerHandler';

    /**
     * @Description      :   global function for before update trigger of receptionLines.
     * @Author           :   D&A TECHNOLOGIES
     * @date             :   
     * @Param            :   newRL	=> new ReceptionLine
     * 					 :   oldMap	=> old Map ReceptionLine
     * @Return           :   void
     **/
    public static void handleBeforeUpdate(list<ReceptionLine__c> newRL, Map<Id, ReceptionLine__c> oldMap){
        PAD.debugLogBegin(CLASS_NAME, 'handleBeforeUpdate', '[newRL] :' + newRL + ' [oldMap] :' + oldMap);

        Set<Id> recpLineIds = new Set<Id>();

        // Identify records that need recalculation
        for (ReceptionLine__c recepLine : newRL) {
            ReceptionLine__c oldRL = oldMap.get(recepLine.Id);
            // Check if Quantity Changed AND it is the correct RecordType
            if(recepLine.ReceivedQuantity__c != oldRL.ReceivedQuantity__c && recepLine.RecordTypeId == EM007_ReceptionLine.RT_ByQuantity ){
                recpLineIds.add(recepLine.Id);
            }
        }

        if(recpLineIds.size() > 0){
            // Query related Purchasing Line details (Unit Price and VAT)
            Map<Id,ReceptionLine__c> mapReceptionLineById = new Map<Id,ReceptionLine__c>(
                                                                (List<ReceptionLine__c>)ObjectUtils.getRecordById(
                                                                        'ReceptionLine__c',
                                                                        'Id,PurchasingLine__r.UnitPriceHT__c,PurchasingLine__r.TVACode__r.VAT__c',
                                                                        recpLineIds));
            
            for(ReceptionLine__c recepLine : newRL){
                // Ensure we have the related data
                if( mapReceptionLineById.containsKey(recepLine.Id) ){
                    
                    ReceptionLine__c fetchedRecLine = mapReceptionLineById.get(recepLine.Id);
                    
                    // 1. Safe retrieval of Unit Price (Default to 0 if null)
                    Decimal unitPrice = 0;
                    if (fetchedRecLine.PurchasingLine__r != null && fetchedRecLine.PurchasingLine__r.UnitPriceHT__c != null) {
                        unitPrice = fetchedRecLine.PurchasingLine__r.UnitPriceHT__c;
                    }

                    // 2. Safe retrieval of VAT Rate (Default to 0 if null)
                    Decimal vatRate = 0;
                    if (fetchedRecLine.PurchasingLine__r != null 
                        && fetchedRecLine.PurchasingLine__r.TVACode__r != null 
                        && fetchedRecLine.PurchasingLine__r.TVACode__r.VAT__c != null) {
                        vatRate = fetchedRecLine.PurchasingLine__r.TVACode__r.VAT__c;
                    }

                    // 3. Safe retrieval of Quantity
                    Decimal quantity = recepLine.ReceivedQuantity__c != null ? recepLine.ReceivedQuantity__c : 0;

                    // 4. Calculate HT Amount
                    Decimal htAmount = quantity * unitPrice;

                    // 5. Calculate TTC Amount: HT + (HT * (VAT / 100))
                    // IMPORTANT: Divided VAT by 100 because Salesforce stores 20% as "20", not "0.20"
                    recepLine.ReceivedTTCAmount__c = htAmount + (htAmount * (vatRate / 100));
                }
            }
        }

        PAD.debugLogEnd(CLASS_NAME, 'handleBeforeInsert', '');
    }
}