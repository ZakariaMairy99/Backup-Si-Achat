/**
 * @author D&A TECHNOLOGIES
 * @description Class Used as a Service for StatusManagement of different objects (reception__c,PurchaseOrder__c,OrderForm__c)
 */
public with sharing class SM002_StatusManagement {
    
    /**
     * @author D&A TECHNOLOGIES

     * @description  
     */
    public static void statusManagement(List<Reception__c> listRecp,map<Id,Reception__c> oldMap) {
        Set<Id> setRecpIds = new Set<Id>();
        Set<Id> setPurchaseOrderIds = new Set<Id>();
        Set<Id> setOrderFormIds = new Set<Id>();
        Map<Id, Reception__c> mapRecepChangedStatus = new Map<Id, Reception__c>();
        for ( Reception__c newRec : listRecp ) {
            Reception__c oldReception = oldMap.get(newRec.Id);
            if (newRec.CloseOrder__c != oldReception.CloseOrder__c && newRec.CloseOrder__c == true) {
                setRecpIds.add(newRec.Id);
            }

            if (newRec.Status__c != oldReception.Status__c && newRec.Status__c == EM006_Reception.STATUS_VALIDE) {
                setPurchaseOrderIds.add(newRec.PurchaseOrder__c);
                setOrderFormIds.add(newRec.OrderForm__c);
            }
            if ( !String.isEmpty(newRec.Status__c) && newRec.Status__c != oldReception.Status__c) {
                mapRecepChangedStatus.put(newRec.Id, newRec);
            }    
        }

        //update ReceptionLines When Receptions are Closed
        if (setRecpIds.size() > 0) {
            SM002_StatusManagement.updateRecpLinesWhenRecpIsClosed(setRecpIds);
        }
        
        //update ReceptionLines When Reception status changed
        if (mapRecepChangedStatus.keySet().size() > 0) {
            SM002_StatusManagement.updateRecpLinesWhenRecpStatusChanged(mapRecepChangedStatus);
        }

        //gestion de satut de DA
        if (setPurchaseOrderIds.size() > 0) {
            SM002_StatusManagement.updatePoStatusWhenRecpIsValidated(setPurchaseOrderIds);
        }

        //gestion de satut de BC
        if (setOrderFormIds.size() > 0) {
            SM002_StatusManagement.updateOfStatusWhenRecpIsValidated(setOrderFormIds);
        }
    }
    
    /**
     * @Description      :   This method update recpetion line status bases on reception status
     * @Author           :   D&A TECHNOLOGIES
     * @Param            :   budgetIds => set of budget Id(s)
     * @Return           :   List<Budget__c> list of budgets
     **/
    public static void updateRecpLinesWhenRecpStatusChanged(Map<Id, Reception__c> mapRecepChangedStatus){
        List<ReceptionLine__c> receptionLinesToUpdate = new List<ReceptionLine__c>();
        Map<Id, List<ReceptionLine__c>> mapListReceptionLineByReceptionId = EM007_ReceptionLine.getMapByRecpIds(mapRecepChangedStatus.keySet());
        
        for (Id recId : mapListReceptionLineByReceptionId.keySet()) {
            String recStatus = mapRecepChangedStatus.get(recId).Status__c;
            for ( ReceptionLine__c recl : mapListReceptionLineByReceptionId.get(recId) ){
                recl.TECH_Status__c = recStatus;
                receptionLinesToUpdate.add(recl);
            }
        }
        if (receptionLinesToUpdate.size() > 0) {
            ObjectUtils.updateByPassingValidation(receptionLinesToUpdate);
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @description methode utilsée dans le trigger afterUpdate de "Reception__c" 
     * ************ une fois on change 'CloseOrder__c' vers 'true' on rempli auto les champs qui sont sur lignes de receptions 
     * @param Set<Id> setRecpIds: list des ids de receptions
     */
    public static void updateRecpLinesWhenRecpIsClosed(Set<Id> setRecpIds) {
        //les receptions qui respectent les conditions pour faire un update aux champs qui existent sur les lignes de reception
        List<ReceptionLine__c> receptionLinesToUpdateList = new List<ReceptionLine__c>();
        Map<Id, List<ReceptionLine__c>> mapListReceptionLineByReceptionId = EM007_ReceptionLine.getMapByRecpIds(setRecpIds);
        for (Id recId : mapListReceptionLineByReceptionId.keySet()) {
            for ( ReceptionLine__c recl : mapListReceptionLineByReceptionId.get(recId) ){
                Decimal tQuantity = 0;
                if (recl.PurchasingLine__r.Quantity__c != null) {
                    tQuantity = recl.PurchasingLine__r.Quantity__c;
                }
                Decimal tQuantityReceived = 0;
                if (recl.PurchasingLine__r.QuantityReceived__c != null) {
                    tQuantityReceived = recl.PurchasingLine__r.QuantityReceived__c;
                }
                Decimal tTTC = 0;
                if (recl.PurchasingLine__r.TTCAmount__c != null) {
                    tTTC = recl.PurchasingLine__r.TTCAmount__c;
                }
                Decimal ttcReceived = 0;
                if (recl.PurchasingLine__r.TTcAmmountReceived__c != null) {
                    ttcReceived = recl.PurchasingLine__r.TTcAmmountReceived__c;
                }
                recl.ReceivedQuantity__c = tQuantity - tQuantityReceived;
                recl.ReceivedTTCAmount__c = tTTC - ttcReceived;
                recl.RefusedQuantity__c = 0;
                recl.RefusedTTCAmount__c = 0;
                receptionLinesToUpdateList.add(recl);
            }
        }

        if (receptionLinesToUpdateList.size() > 0) {
            ObjectUtils.updateByPassingValidation(receptionLinesToUpdateList);
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @description methode utilisée dans le trigger afterUpdate de "Reception__c" 
     * ************ une fois on change 'Status__c' vers 'Validé(e)' dans reception ,on récupère la DA liée 
     * ************ et on verifie est-ce que tte les receptions liées à cette DA ,sont fermées ou pas 
     * ************ Si Oui=> on change le statut de DA vers 'Reçue' Si non=> vers "Partiellement reçue"
     * @param Set<Id> setPurchaseOrderIds : list des ids de DA
     */
    public static void updatePoStatusWhenRecpIsValidated(Set<Id> setPurchaseOrderIds) {
        Map<Id, List<Reception__c>> mapListReceptionsByPo = EM006_Reception.getMapByPoIds(setPurchaseOrderIds);
        Set<Id> setPoPartiallyReceived = new Set<Id>();
        Set<Id> setPoTotallyReceived = new Set<Id>();
        for (Id poId : mapListReceptionsByPo.keySet()) {
            Integer i = 0;
            for (Reception__c recp : mapListReceptionsByPo.get(poId)) {
                if (recp.CloseOrder__c == true && recp.Status__c != EM006_Reception.STATUS_BEING_CREATED && recp.Status__c != EM006_Reception.STATUS_REJECTED) {
                    i++;
                }
            }
            if ( mapListReceptionsByPo.get(poId).size() > 0 && mapListReceptionsByPo.get(poId).size() == i ) {
                setPoTotallyReceived.add(poId);
            } else if ( mapListReceptionsByPo.get(poId).size() > 0 && i > 0 && mapListReceptionsByPo.get(poId).size() > i ) {
                setPoPartiallyReceived.add(poId);
                //system.debug('--mapListReceptionsByPo-- ++++ ' + mapListReceptionsByPo.get(poId).size() + ' ||||||||| ' + i );
            }
        }

        //update PoPartiallyReceived
        if (setPoPartiallyReceived.size() > 0) {
            List<PurchaseOrder__c> listPoPartiallyReceivedToUpdate = EM002_PurchaseOrder.getListByIds(setPoPartiallyReceived);
            for (PurchaseOrder__c poObj : listPoPartiallyReceivedToUpdate) {
                poObj.Status__c = EM002_PurchaseOrder.STATUS_PARTIALLY_RECEIVED;
            }
            if (listPoPartiallyReceivedToUpdate.size() > 0) {
                ObjectUtils.updateByPassingValidation(listPoPartiallyReceivedToUpdate);
            }
        }

        //update PoTotallyReceived
        if (setPoTotallyReceived.size() > 0) {
            List<PurchaseOrder__c> listPoTotallyReceivedToUpdate = EM002_PurchaseOrder.getListByIds(setPoTotallyReceived);
            for (PurchaseOrder__c poObj : listPoTotallyReceivedToUpdate) {
                poObj.Status__c = EM002_PurchaseOrder.STATUS_RECEIVED;
            }
            if (listPoTotallyReceivedToUpdate.size() > 0) {
                ObjectUtils.updateByPassingValidation(listPoTotallyReceivedToUpdate);
            }
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @description methode utilisée dans le trigger afterUpdate de "Reception__c" 
     * ************ une fois on change 'Status__c' vers 'Validé(e)' dans reception ,on récupère le BC lié 
     * ************ et on verifie est-ce que tte les receptions liées à ce BC ,sont fermées ou pas 
     * ************ Si Oui=> on change le statut de BC vers 'Reçue' Si non=> vers "Partiellement reçue"
     * @param Set<Id> setOrderFormIds : list des ids de BC
     */
    public static void updateOfStatusWhenRecpIsValidated(Set<Id> setOrderFormIds) {
        Map<Id, List<Reception__c>> mapListReceptionsByOF = EM006_Reception.getMapByOfIds(setOrderFormIds);
        Set<Id> setOfPartiallyReceived = new Set<Id>();
        Set<Id> setOfTotallyReceived = new Set<Id>();
        for (Id ofId : mapListReceptionsByOF.keySet()) {
            Integer i = 0;
            for (Reception__c recp : mapListReceptionsByOF.get(ofId)) {
                if (recp.CloseOrder__c == true && recp.Status__c != EM006_Reception.STATUS_BEING_CREATED && recp.Status__c != EM006_Reception.STATUS_REJECTED ) {
                    i++;
                }
            }
            if (mapListReceptionsByOF.get(ofId).size() > 0 && mapListReceptionsByOF.get(ofId).size() == i) {
                setOfTotallyReceived.add(ofId);
            } else if ( mapListReceptionsByOF.get(ofId).size() > 0 && i > 0 && mapListReceptionsByOF.get(ofId).size() > i ) {
                setOfPartiallyReceived.add(ofId);
            }
        }

        //update ofPartiallyReceived
        if (setOfPartiallyReceived.size() > 0) {
            List<OrderForm__c> listOfPartiallyReceivedToUpdate = EM005_OrderForm.getListByIds(setOfPartiallyReceived);
            for (OrderForm__c ofObj : listOfPartiallyReceivedToUpdate) {
                ofObj.Status__c = EM005_OrderForm.STATUS_PARTIALLY_RECEIVED;
            }
            if (listOfPartiallyReceivedToUpdate.size() > 0) {
                ObjectUtils.updateByPassingValidation(listOfPartiallyReceivedToUpdate);
            }
        }

        //update setOfTotallyReceived
        if (setOfTotallyReceived.size() > 0) {
            List<OrderForm__c> listFoTotallyReceivedToUpdate = EM005_OrderForm.getListByIds(setOfTotallyReceived);
            for (OrderForm__c foObj : listFoTotallyReceivedToUpdate) {
                foObj.Status__c = EM005_OrderForm.STATUS_RECEIVED;
            }
            if (listFoTotallyReceivedToUpdate.size() > 0) {
                ObjectUtils.updateByPassingValidation(listFoTotallyReceivedToUpdate);
            }
        }
    }
}