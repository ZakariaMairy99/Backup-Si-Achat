({
    doInit: function(component, event, helper) {
        let status = component.get('v.status') + '';
        component.set('v.statusCss', status.substring(0,2) );
    },
    
    // Allows selecting the tile by clicking the card body
    onCardClick: function(component, event, helper) {
        if(component.get("v.mode") === 'EDIT' || component.get("v.mode") === 'DELETE') {
            let isSelected = component.get("v.selected");
            component.set("v.selected", !isSelected);
            
            // Re-use the checkbox logic to fire the event
            this.onCheck(component, event, helper);
        }
    },

    onCheck: function(component, event, helper) {
        let selected = component.get("v.selected");
        let selectedStep = component.get("v.orderStep");
        var compEvent = component.getEvent("selectStep");

        if(selected){
            compEvent.setParams({
                "selectedStep" : selectedStep,
                "userOrGroupStatus" : component.get('v.status'),
                "userOrGroupName" : component.get('v.emailAddress')
            });
            compEvent.fire();
        }else{
            compEvent.setParams({
                "selectedStep" : 'NONE',
                "userOrGroupStatus" : ''
            });
            compEvent.fire();
        }
    },
})