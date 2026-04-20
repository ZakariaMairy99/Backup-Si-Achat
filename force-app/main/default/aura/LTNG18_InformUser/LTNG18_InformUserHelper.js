({
    doInit : function(component, event, helper) {
        let message = component.get('v.message');
        let firstField = component.get('v.firstField');
        let secondField = component.get('v.secondField');
        if(firstField && secondField && message){
            let tab = [];
            tab.push('Id');
            if(firstField.includes("__c")){
                tab.push(firstField);
            }
            if(secondField.includes("__c")){
                tab.push(secondField);
            }
            if(message.includes("$Label")){
                component.set('v.displayedMessage', $A.getReference(message));
                
            }else{
                component.set('v.displayedMessage', message);
            }
            component.set('v.fields', tab);
            component.set('v.loadData', true);
        }
    }
})