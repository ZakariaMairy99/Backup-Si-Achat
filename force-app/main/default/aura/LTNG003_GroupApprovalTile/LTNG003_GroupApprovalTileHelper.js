({
    getGroupMembers : function(component, event, helper) {
        var action = component.get('c.getGroupMembersById');
        action.setParams({
            grpId : component.get('v.id')
        });
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let users = [];
                var result = response.getReturnValue();
                result.forEach(function(user) {
                    users.push({
                        name : user.Name,
                        imgUrl : user.SmallPhotoUrl,
                    });
                });
                component.set('v.users', users);
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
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