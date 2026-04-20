({
    doInit: function(component, event, helper) {
        var service = component.find("service");
        service.validateApproval($A.getCallback(function(error,message){
            component.set("v.errorMessage",message);
            if(message != null){
               component.set("v.showError",true); 
            }else{
                component.set("v.showError",false);
            }
            component.set("v.showContent", true);
        }));
        
        
    },
    reject: function(component, event, helper) {
        component.set("v.disabled", true);
        debugger;
        var service = component.find("service");
        service.reject($A.getCallback(function(error,message){
            window.location.reload(); 
        }));
    },
    cancel: function(component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();
    },
    commentChange : function(component, event, helper) {
        let comment = component.get('v.comment');
        if ( comment && comment.replace(/\s/g, '').length == 0) {
            component.set('v.disabled', true);
        }else{
            component.set('v.disabled', false);
        }
    },
})