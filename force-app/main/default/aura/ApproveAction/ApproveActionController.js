({
    doInit: function(component, event, helper) {
        var service = component.find("service");
        service.validateApproval($A.getCallback(function(error,message){
            debugger;
            component.set("v.errorMessage",message);
            if(message != null){
                component.set("v.showError",true); 
            }else{
                component.set("v.showError",false);
            }
            component.set("v.showContent", true);
        }));
    },
    approve: function(component, event, helper) {
        console.log(' approve ');
        component.set("v.disabled", true);
        var service = component.find("service");
        console.log(' Calling service ');
        service.approve($A.getCallback(function(error,message){
            if (error && Array.isArray(error) && error.length > 0) {
                console.log(' errr '+JSON.stringify(error));
                console.log(' error[0].message '+error[0].message);
                var toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    "title": "Erreur!",
                    "type" : "error",
                    "mode":"sticky",
                    "message": error[0].message
                });
                toastEvent.fire();
            }else{
                window.location.reload(); 

            }

        
        }));
    },
    cancel: function(component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();
    },
})