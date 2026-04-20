({
	doInit : function(component, event, helper) {
		helper.loadFiles(component, event, helper);
	},
    loadFiles : function(component, event, helper) {
        var action = component.get('c.getFiles');
        action.setParams({
            recordId		: component.get('v.recordId'),
            objectApiName	: component.get('v.sObjectName')
        });
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let result = response.getReturnValue();
                console.error('--------');
                console.log(result);
                component.set('v.files', result);
                component.set('v.componentReady', true);
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
            }else{
                helper.handleErrors( $A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
            }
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