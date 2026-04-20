({
    deleteApprover: function(component, event, helper){
        let recordId = component.get('v.recordId');
        
        let stepOrder = component.get('v.selectedStep');
        let groupOrUserName = component.get('v.groupOrUserNameSelected');
        let comment = component.get('v.comment');
        
        /**Call apex */
        var action = component.get('c.deleteApprover');
        action.setParams({
            recordId        : recordId,
            stepOrder       : stepOrder,
            groupOrUserName : groupOrUserName,
            comment         : comment
        });
        debugger;
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let result = response.getReturnValue();
                $A.util.toggleClass(component.find('spinner'), 'slds-hide');
                helper.showToast('success','Success!', groupOrUserName + ' ' +$A.get("$Label.c.LTNG007_ApproverSuccessfullyDeleted"));
                $A.get('e.force:refreshView').fire();
                $A.get("e.force:closeQuickAction").fire();                
            }else if(response.getState() === "ERROR"){
                $A.util.toggleClass(component.find('spinner'), 'slds-hide');
                helper.handleErrors(response.getError());
            }else {
                $A.util.toggleClass(component.find('spinner'), 'slds-hide');
                helper.showToast('error','Erreur!', $A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
            }
        });
        $A.enqueueAction(action);
    },
    showToast : function(type, title, message){
        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "type": type,
            "title": title,
            "message": message
        });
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