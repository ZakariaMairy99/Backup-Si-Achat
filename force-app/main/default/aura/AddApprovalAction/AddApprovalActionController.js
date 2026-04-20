({
	doInit: function(component, event, helper) {
        helper.hlpDoInit(component);
    },
    approve: function(component, event, helper) {
        helper.hlpApprovActions(component,true);
    },
    reject: function(component, event, helper) {
        helper.hlpApprovActions(component,false);
    },
    jsAddApprover: function(component, event, helper) {
        helper.hlpAddApprover(component);
    }
})