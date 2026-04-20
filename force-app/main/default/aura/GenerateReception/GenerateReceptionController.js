({
    doInit: function (component, event, helper) {
        console.log("doInit");
        var action = component.get('c.checkOFReceptions');
        action.setParams({
            recordId: component.get("v.recordId")
        });
        action.setCallback(this, function (response) {
            var state = response.getState();
            console.log(' - helper - getReception state' + state);
            console.log(' - helper - getReception component.isValid()' + component.isValid());
            if (component.isValid() && state === "SUCCESS") {
                console.log(' - helper - getMyCase response.getReturnValue()' + response.getReturnValue());
                if (response.getReturnValue() != null) {
                    component.set("v.isWarning", response.getReturnValue());
                }
            }
        })
        $A.enqueueAction(action);
    }, 
    
    clickCreate: function (component, event, helper) {
        event.preventDefault();
        var validsendForm = component.find('receptionform').reduce(function (validSoFar, inputCmp) {
            // Displays error messages for invalid fields
            inputCmp.showHelpMessageIfInvalid();
            return validSoFar && inputCmp.get('v.validity').valid;
        }, true);
        // If we pass error checking, do some real work
        if (validsendForm == true) {
            component.set("v.Spinner", true);
            helper.getReception(component, event, helper);
        } else {
            helper.handleErrors('Veuillez remplir la Date de réception et réessayer');
        }
    },
    handleRecordUpdated: function (component, event, helper) {
        //added by :aniss Mbk => to get status of current record
        let statusObj = component.get("v.recordFields.Status__c");
        if (statusObj == 'Réceptionné') {
            $A.get("e.force:closeQuickAction").fire();
            helper.handleErrors('Votre bon de commande a été déjà réceptionné');
            component.set("v.showReception", false);
        } else {
            component.set("v.showReception", true);
        }
    }
})