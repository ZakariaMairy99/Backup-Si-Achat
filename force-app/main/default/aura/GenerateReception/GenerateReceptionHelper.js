({
    getReception: function (component, event, helper) {
        var action = component.get('c.getReception');
        console.log(' - helper - getReception recordId :' + component.get("v.recordId"));
        action.setParams({
            recordId: component.get("v.recordId"),
            receptionClose: component.get("v.receptionClose"),
            receptionDate: component.get("v.receptionDate")
        });
        action.setCallback(this, function (response) {
            var state = response.getState();
            console.log(' - helper - getReception state' + state);
            console.log(' - helper - getReception component.isValid()' + component.isValid());
            if (component.isValid() && state === "SUCCESS") {
                console.log(' - helper - getMyCase response.getReturnValue()' + response.getReturnValue());
                if (response.getReturnValue() != null) {
                    component.set("v.receptionId", response.getReturnValue());
                    // Stop spinner and show success toast
                    component.set("v.Spinner", false);
                    let toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title: "Succès",
                        message: "Réception créée avec succès",
                        type: "success",
                        mode: "dismissible"
                    });
                    toastEvent.fire();

                    // Close the quick action modal instead of navigating to avoid a full page reload
                    $A.get("e.force:closeQuickAction").fire();

                    // Optionally refresh the parent view without a full reload:
                    // $A.get("e.force:refreshView").fire();
                }
            }else if(state === "ERROR"){
                component.set("v.Spinner", false);
                console.log('There was a problem : '+response.getError());
                var errors = response.getError();
                helper.handleErrors(errors);
            }
        })
        $A.enqueueAction(action);
    },
    redirectToSobject: function (component, event, helper) {
        var navEvt = $A.get("e.force:navigateToSObject");
        navEvt.setParams({
            "recordId": component.get("v.receptionId")
        });
        navEvt.fire();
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