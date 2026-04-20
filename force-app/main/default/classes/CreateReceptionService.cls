public class CreateReceptionService {
    
    public final static String STATUS_ENCOURS_CREATION='En cours de création';
    
    public static id createReception(Id recordId,Date receptionDate,Boolean receptionClose){
        id createdId = null;
        map<Id,OrderForm__c> mapOrderFById = EM005_OrderForm.getMapByIds(new Set<Id> {recordId});
        map<id,Reception__c> mapReceptionToCreateById = new map<id,Reception__c>();
        Map<Id,list<PurchasingLine__c>> mapPolByBcId = EM004_PurchasingLine.getMapByBCIds(new Set<Id> {recordId});
        list<ReceptionLine__c> listReceptionLineToCtreate = new list<ReceptionLine__c>();
        for(id bcId: mapPolByBcId.keySet()){
            OrderForm__c bc = mapOrderFById.get(bcId);
            Reception__c rec = new Reception__c();
            //debut-aniss
            rec.CurrencyIsoCode = bc.CurrencyIsoCode;
            //end
            rec.PurchaseOrder__c = bc.PurshaseOrder__c;
            rec.Provider__c = bc.Provider__c;
            rec.OrderForm__c = bc.id;
            rec.ReceptionDate__c = receptionDate;
            rec.Status__c = STATUS_ENCOURS_CREATION;
            rec.CloseOrder__c = receptionClose;
            if(bc.ReceptionBy__c == 'Quantité'){
               rec.RecordTypeId = EM006_Reception.RT_ByQuantity; 
            }else{
               rec.RecordTypeId = EM006_Reception.RT_ByAmount; 
            }
            mapReceptionToCreateById.put(bc.id,rec);
        }
        if(mapReceptionToCreateById.values().size()>0){
            insert mapReceptionToCreateById.values();
        }
        
        for(id bcId: mapPolByBcId.keySet()){
            for(PurchasingLine__c pol:mapPolByBcId.get(bcId)){
                ReceptionLine__c recl= new ReceptionLine__c();
                recl.PreviousAcceptedQuantity__c = pol.QuantityReceived__c;
                recl.PreviousTTCAcceptedAmount__c = pol.TTcAmmountReceived__c;
                recl.Product__c = pol.Product__c;
                recl.PurchasingLine__c = pol.Id;
                recl.Reception__c = mapReceptionToCreateById.get(bcId).Id;
                if(receptionClose){
                    Decimal tQuantity  = 0;
                    System.debug('pol.Quantity__c'+pol.Quantity__c);
                    if(pol.Quantity__c != null){
                        tQuantity =  pol.Quantity__c;
                    }
                    Decimal tQuantityReceived  = 0;
                    System.debug('pol.QuantityReceived__c'+pol.QuantityReceived__c);
                    if(pol.QuantityReceived__c != null){
                        tQuantityReceived = pol.QuantityReceived__c;
                    }
                    Decimal tTTC  = 0;
                    System.debug('pol.TTCAmount__c'+pol.TTCAmount__c);
                    if(pol.TTCAmount__c != null){
                        tTTC = pol.TTCAmount__c;
                    }
                    Decimal ttcReceived  = 0;
                    System.debug('pol.TTcAmmountReceived__c'+pol.TTcAmmountReceived__c);
                    if(pol.TTcAmmountReceived__c != null){
                        ttcReceived = pol.TTcAmmountReceived__c;
                    }
                    
                    recl.ReceivedQuantity__c = tQuantity - tQuantityReceived;
                    recl.ReceivedTTCAmount__c =  tTTC - ttcReceived;
                    recl.RefusedQuantity__c = 0;
                    recl.RefusedTTCAmount__c = 0;                    
                }else{
                    recl.ReceivedQuantity__c = 0;
                    recl.ReceivedTTCAmount__c = 0;
                    recl.RefusedQuantity__c = 0;
                    recl.RefusedTTCAmount__c = 0;
                }
                
                if(mapOrderFById.get(bcId).ReceptionBy__c == 'Quantité'){
                    recl.RecordTypeId = EM007_ReceptionLine.RT_ByQuantity; 
                }else{
                    recl.RecordTypeId = EM007_ReceptionLine.RT_ByAmount; 
                }
                listReceptionLineToCtreate.add(recl);
            }
        }
        if(listReceptionLineToCtreate.size()>0){
            insert listReceptionLineToCtreate;
        }
        if(mapReceptionToCreateById.get(recordId) !=  null){
             return mapReceptionToCreateById.get(recordId).Id;
        }else{
            return null;
        }
       
    }
    

}