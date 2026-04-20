({
    doInit : function(component, event, helper) {
        let status = component.get('v.status') + '';
        component.set('v.statusCss', status.substring(0,2) );
        helper.getGroupMembers(component, event, helper);
    },
    showGroupMembers : function(component, event, helper) {
        component.set("v.isOpen", true);
    },
    closeModel : function(component, event, helper) {
        component.set("v.isOpen", false);
    },
    onCheck: function(component, event, helper) {
        let checkBox = component.find("checkbox");
        let selected = checkBox.get("v.value");
        console.log('step selected : ' + component.get("v.orderStep") );
        if(selected){
            let selectedStep = component.get("v.orderStep");
            var compEvent = component.getEvent("selectStep");
            compEvent.setParams({
                "selectedStep" : selectedStep,
                "userOrGroupStatus" : component.get('v.status'),
                "userOrGroupName" : component.get('v.fullName')
            });
            compEvent.fire();
        }else{
            var compEvent = component.getEvent("selectStep");
            compEvent.setParams({
                "selectedStep" : 'NONE',
                "userOrGroupStatus" : ''
            });
            compEvent.fire();
        }
    },
})