({
    doInit : function(component, event, helper) {
        helper.showSpinner(component);
        helper.getUserCountry(component, event, helper);
        //helper.getToBeAssignedInvoices(component, event, helper);
    },
    handleStepChanged : function(component, event, helper) {
        let selecteStep = event.getParam("selectedStep");
        let lastAction = event.getParam("lastAction");
        let invoice = event.getParam("invoice");
        let totalInvoices = component.get("v.totalInvoices");
        let invoices = component.get('v.invoiceList');

        if(lastAction){
            invoices.forEach(currentTab => {
                if(currentTab.fileId == component.get('v.currentPdf')){
                    currentTab.lastAction = lastAction;
                    currentTab.invoice = invoice;
                }
            });
            console.log(invoices);
        }
        component.set('v.invoiceList', invoices);

        if( selecteStep <= totalInvoices && selecteStep > 0 ){
            component.set('v.refreshHelper', false);
            component.set('v.currentInvoiceStep', selecteStep);
            component.set('v.currentInvoice', invoices[selecteStep - 1].invoice);
            component.set('v.currentPdf', invoices[selecteStep - 1].fileId);
            component.set('v.currentInvoiceLastAction', invoices[selecteStep - 1].lastAction);
            component.set('v.refreshHelper', true);
        }else{
            //helper.showToast('success', '', 'Success message');
            $A.get("e.force:closeQuickAction").fire();
        }
    }
})