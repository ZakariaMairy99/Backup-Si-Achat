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
                helper.showToast( component.get('v.file.finishUploadSuccessMessage') , "success");
                $A.get('e.force:refreshView').fire();
            } else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
            }
            helper.hideSpinner(component);
        });
        $A.enqueueAction(action);
    },

    deleteFile : function(component) {
        var helper = this;
        helper.showSpinner(component);

        var action = component.get("c.deleteContentDocument");
        action.setParams({
            contentDocumentId : component.get("v.file.contentDocumentId")
        });

        action.setCallback(this, function(response) {
            if (response.getState() === "SUCCESS") {
                // Update UI: Clear the file data so the Upload Box reappears
                var file = component.get("v.file");
                file.alreadyUploaded = false;
                file.contentDocumentId = null;
                component.set("v.file", file);

                helper.showToast("Fichier supprimé avec succès", "success");
                $A.get('e.force:refreshView').fire();
            } else {
                helper.handleErrors(response.getError());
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
        let toastEvent = $A.get("e.force:showToast");
        if(toastEvent){
            toastEvent.setParams({
                title: variant === "error" ? "Erreur" : "Succès",
                message: message,
                type: variant
            });
            toastEvent.fire();
        }
    },
    handleErrors: function (errors) {
        let message = "Unknown error";
        if (errors && Array.isArray(errors) && errors.length > 0) {
            message = errors[0].message;
        }
        this.showToast(message, "error");
    }
})