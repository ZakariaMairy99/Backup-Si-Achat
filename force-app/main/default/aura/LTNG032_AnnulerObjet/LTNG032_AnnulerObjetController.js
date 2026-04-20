({
    onClickSubmitAction : function(component, event, helper) {
        // Lock button to prevent double submit
        component.set("v.disabled", true);
        
        let recordId = component.get('v.recordId');
        let commentaire = component.get('v.comment');
        var action = component.get('c.recordCanceled');
        
        action.setParams({
            recordId: recordId,
            comment: commentaire
        });

        action.setCallback(this, function (actionResult) {
            var statut = actionResult.getState();
            
            if (statut === "SUCCESS") {
                helper.handleSuccess("Votre enregistrement a été annulé !");
                // Refresh the view to show changes without killing the Toast
                $A.get('e.force:refreshView').fire();
                // Close the modal
                $A.get("e.force:closeQuickAction").fire();
            } 
            else if (statut === "ERROR") {
                helper.handleErrors(actionResult.getError());
                // Re-enable button so user can try again
                component.set("v.disabled", false);
            } 
            else {
                console.error("Unknown Error");
                component.set("v.disabled", false);
            }
        });
        
        $A.enqueueAction(action);
    },

    onClickCancelAction : function(component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();
    },

    commentChange : function(component, event, helper) {
        let comment = component.get('v.comment');
        
        // Logic: Disable if Null, Undefined, or only whitespace
        if (!comment || comment.trim().length === 0) {
            component.set('v.disabled', true);
        } else {
            component.set('v.disabled', false);
        }
    }
})