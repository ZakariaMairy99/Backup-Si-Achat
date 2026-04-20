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
    getUser : function(component, event, helper){
        var action = component.get('c.getLoggedInUser');
		action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let user = response.getReturnValue();
                console.log(user);
                component.set('v.user',user);
                helper.getScannedInvoices(component, event, helper);
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
                helper.hideSpinner(component);
            }else{
                helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
                helper.hideSpinner(component);
            }
        });
        $A.enqueueAction(action);
    },
    getScannedInvoices : function(component, event, helper) {
        var action = component.get('c.getScannedInvoicesWithFileId');
        let self = this;
        action.setCallback(self, function(response) {
            if(response.getState() === 'SUCCESS') {
                let invoices = [];
                let result = response.getReturnValue();
                let mapInvoice = Object.entries(result);
                
                if(mapInvoice.length > 0){

                    mapInvoice.forEach(tab => {
                        invoices.push({
                        	fileId      : tab[0],
                            invoice     : tab[1],
                            lastAction  : ''
                        });
                    });
                    component.set('v.totalInvoices', invoices.length);
                    component.set('v.currentInvoiceStep', 1);
                    component.set('v.currentInvoice', invoices[0].invoice);
                    component.set('v.currentPdf', invoices[0].fileId);
                    component.set('v.currentInvoiceLastAction', invoices[0].lastAction);
                    component.set('v.invoiceList',invoices);
                	debugger;
                }else{
                    //self.showToast('warning', 'Erreur', 'Pas d\'enregistrement');
                    console.log('no invoice to index');
                }
            }else{
                helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
            }
    		component.set('v.componentReady', true);
            helper.hideSpinner(component);
        });
        $A.enqueueAction(action);
    },
    showSpinner : function(component){
        component.set('v.spinner', '');
    },
    hideSpinner : function(component){
        component.set('v.spinner', 'slds-hide');
    },
    handleErrors: function (errors) {
        // Configure error toast
        let toastParams = {
            mode:"sticky",
            title: "Erreur",
            message: errors, // Default error message
            type: "error"
        };
        // Pass the error message if any
        if (errors && Array.isArray(errors) && errors.length > 0) {
            toastParams.message = errors[0].message;
        }
        // Fire error toast
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams(toastParams);
        toastEvent.fire();
    }
})