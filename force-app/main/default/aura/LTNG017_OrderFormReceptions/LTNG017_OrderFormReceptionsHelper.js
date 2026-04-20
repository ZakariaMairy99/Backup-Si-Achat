({
    showToast : function(type, title, message){
        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "type": type,
            "title": title,
            "message": message
        });
        toastEvent.fire();
    },
    showSpinner : function(component){
        component.set('v.spinner', '');
    },
    hideSpinner : function(component){
        component.set('v.spinner', 'slds-hide');
    },
    getReceptionsOfOrderForm : function(component, event, helper){

        var action = component.get('c.getPossibleReceptionsByOrderForm');
        action.setParams({
            orderFormId : component.get('v.invoiceRecord.OrderForm__c')
        });
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let result = response.getReturnValue();
                if(result){
                    if(result.length > 0){
                        console.error('receptions');
                        console.error(result);
                        component.set('v.orderFormReceptions', result);
                    }
                }else{
                    helper.showToast('warning', 'Erreur', 'Impossible d\'obtenir les lignes de commande, veuillez réessayer plus tard');
                }
            }else{
                helper.showToast('error', 'Erreur', 'Une erreur interne s\'est produite, veuillez contacter votre administrateur');
            }
            component.set('v.componentReady', true);
            helper.hideSpinner(component);
        });
        $A.enqueueAction(action);
    },
})