({
    handleRecordUpdated : function(component, event, helper) {
        var eventParams = event.getParams();
        if(eventParams.changeType === "LOADED") {
            component.set('v.componentReady', false);
            component.set('v.orderFormReceptions', [] );
            let status = component.get('v.invoiceRecord.Status__c');

            let contract = component.get('v.invoiceRecord.Contract__c');
            let orderForm = component.get('v.invoiceRecord.OrderForm__c');
            let invoice = component.get('v.invoiceRecord.Invoice__c');
            if(contract){
                alert('related to contract');
                component.set('v.invoiceRelatedTo', 'Contract__c');
                helper.hideSpinner(component);
            }else if(orderForm){
                component.set('v.invoiceRelatedTo', 'OrderForm__c');
                helper.getReceptionsOfOrderForm(component, event, helper);
            }else if(invoice){
                component.set('v.invoiceRelatedTo', 'Invoice__c');
                alert('related to invoice');
                helper.hideSpinner(component);
            }

        } else if(eventParams.changeType === "CHANGED") {
            //re init data if record data changed
            component.find('recordLoader').reloadRecord(true);
            helper.hideSpinner(component);
        } else if(eventParams.changeType === "REMOVED") {
            // record is deleted
        } else if(eventParams.changeType === "ERROR") {
            component.set('v.componentReady', true);
            helper.hideSpinner(component);
        }
    }
})