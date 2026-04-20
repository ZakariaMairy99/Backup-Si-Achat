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
    fireNextUpdateEvent : function(component, lastAction, invoice) {
        var compEvent = component.getEvent("selectStep");
        compEvent.setParams({
            "selectedStep"  :   component.get('v.currentInvoiceStep') + 1,
            "lastAction"    :   lastAction,
            "invoice"       :   invoice
        });
        compEvent.fire();
    },
    firePreviousUpdateEvent : function(component) {
        var compEvent = component.getEvent("selectStep");
        compEvent.setParams({
            "selectedStep" : component.get('v.currentInvoiceStep') - 1
        });
        compEvent.fire();
    },
    showSpinner : function(component){
        component.set('v.spinner', '');
    },
    hideSpinner : function(component){
        component.set('v.spinner', 'slds-hide');
    },
    updateCurrentInvoice : function(component, event, helper){
        helper.showSpinner(component);
        let assignedToId = component.get('v.selectedComptable.Id');

        if(assignedToId){
            var action = component.get('c.updateAssignedToInvoice');
            action.setParams({
                invoiceId               : component.get('v.invoice.Id'),
                assignedToId            : assignedToId,
            });
            action.setCallback(this, function(response) {
                if(response.getState() === 'SUCCESS') {
                    let result = response.getReturnValue();
                    if(result){
                        console.error(' ==========> Updated invoice :');
                        console.log(result);
                        helper.showToast('success', result.Name, $A.get("$Label.c.LTNG_InvoiceUpdated"));
                        helper.fireNextUpdateEvent(component, 'AFFECTED', result);
                    }
                }else if(response.getState() === "ERROR"){
                    var errors = action.getError();
                    helper.handleErrors(action.getError());
                }else{
                    helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
                }
                helper.hideSpinner(component);
            });
            $A.enqueueAction(action);
        }else{
            helper.showToast('warning', '', 'Formulaire non complété');
            helper.hideSpinner(component);
        }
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