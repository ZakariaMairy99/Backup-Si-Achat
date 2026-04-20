({
    addApproval: function(component, event, helper){
        let message = '';
        let userOrGroup = component.get('v.selectedObjectName');
        let country=component.get('v.country');
        
        let recordId = component.get('v.recordId');
        let groupId = null;
        let groupName = null;
        let emailtxt  = null;
        let userIdToAdd = null;
        let userName = null;
        
        if(userOrGroup === 'User'){
            userIdToAdd = component.get('v.selectedLookUpRecord.Id');
            userName = component.get('v.selectedLookUpRecord.Name');
            message += userName;
        }else if(userOrGroup === 'Group'){
            groupId = component.get('v.selectedLookUpRecord.Id');
            groupName = component.get('v.selectedLookUpRecord.Name');
            message += groupName;
        }else{
            // Email selection
            emailtxt = component.get('v.emailInput');
            message += emailtxt;
        }
        message += ' bien ajouté en tant que \'' + component.get('v.appType') + '\'';
        
        let stepOrder = component.get('v.selectedStep');
        let IsObservator = component.get('v.appType') === 'Approbateur' ? false : true;
        let isBefore = component.get('v.where') === 'Before' ? true : false;
        let comment = component.get('v.comment');
        
        
        /**Call apex */
        var action = component.get('c.addApprover');
        action.setParams({
            recordId    : recordId,
            groupId     : groupId,
            groupName   : groupName,
            userIdToAdd : userIdToAdd,
            userName    : userName,
            email       : emailtxt, // Added email parameter
            stepOrder   : stepOrder,
            IsObservator: IsObservator,
            isBefore    : isBefore,
            comment     : comment,
           
        });
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                $A.util.toggleClass(component.find('spinner'), 'slds-hide');
                helper.showToast('success','Success!', message);
                $A.get('e.force:refreshView').fire();
                $A.get("e.force:closeQuickAction").fire();
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
                $A.util.toggleClass(component.find('spinner'), 'slds-hide');
            }else{
                helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
                $A.util.toggleClass(component.find('spinner'), 'slds-hide');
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