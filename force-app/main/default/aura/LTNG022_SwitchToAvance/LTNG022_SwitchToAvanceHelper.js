({
	doInit : function(component, event, helper) {
        var action = component.get('c.switchInvoiceToAvance');
        action.setParams({
            invoiceId    : component.get('v.recordId')
        });
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                $A.get('e.force:refreshView').fire();
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
            }else{
                helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
            }
        });
        $A.enqueueAction(action);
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