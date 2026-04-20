({
    renameFile : function(component, event, helper) {
        helper.showSpinner(component);
        var action = component.get('c.renameLastFileToMatchMdt');
        action.setParams({
            recordId		: component.get('v.recordId'),
            objectApiName	: component.get('v.sObjectName'),
            fileWrapper     : component.get('v.file')
        });
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let result = response.getReturnValue();
               
                component.set('v.file', result);
                component.set('v.fileLabel', result.fileLabel);
                helper.showToast( component.get('v.file.finishUploadSuccessMessage') , "success");
                $A.get('e.force:refreshView').fire();
                
                helper.hideSpinner(component);
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
            }else{
                helper.handleErrors( $A.get("ERROR"));
            }
            helper.hideSpinner(component);
        });
        $A.enqueueAction(action);
    },
    showSpinner : function(component){
        component.set('v.loading', true);
    },
    hideSpinner : function(component){
        component.set('v.loading', false);
    },
    showToast : function(message, variant){
        let toastParams = {
            title: "Succès",
            message: message,
            type: variant
        };
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams(toastParams);
        toastEvent.fire();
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