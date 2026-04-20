({
    doInit : function(component, event, helper) {
        let status = component.get('v.status') + '';
        component.set('v.statusCss', status.substring(0,2) );
    },
    handleValueChange : function(component, event, helper) {
        let status = component.get('v.status') + '';
        component.set('v.statusCss', status.substring(0,2) );
    },
})