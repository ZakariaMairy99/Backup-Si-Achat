({
    doInit : function(component, event, helper) {
        helper.doInit(component, event, helper);
    },
    handleRecordUpdated : function(component, event, helper) {
        var eventParams = event.getParams();
        if(eventParams.changeType === "LOADED") {
            console.log("Record is loaded successfully.");
       
            let firstField = component.get('v.firstField');        
            let secondField = component.get('v.secondField');
            
            let operator = component.get('v.operator');
            if(firstField.includes("__c")){
                firstField = component.get('v.simpleRecord.' + firstField); 
            }
            if(secondField.includes("__c")){
                secondField = component.get('v.simpleRecord.' + secondField);
            }
            console.log(firstField + '  ' + operator + ' ' + secondField + ' : ' + component.get('v.displayedMessage'));
            switch(operator) {
                case 'Equal':
                    component.set('v.conditionTrue', (firstField === secondField || firstField == secondField) );
                    console.log('Condition is : ' + component.get('v.conditionTrue'));
                    break;
                case 'Not equal':
                    component.set('v.conditionTrue', (firstField !== secondField || firstField != secondField) );
                    console.log('Condition is : ' + component.get('v.conditionTrue'));
                    break;
                case 'Less than':
                    component.set('v.conditionTrue', firstField < secondField );
                    console.log('Condition is : ' + component.get('v.conditionTrue'));
                    break;
                case 'Greater than':
                    component.set('v.conditionTrue', firstField > secondField );
                    console.log('Condition is : ' + component.get('v.conditionTrue'));
                    break;
                case 'Less than or equal':
                    component.set('v.conditionTrue', firstField <= secondField );
                    console.log('Condition is : ' + component.get('v.conditionTrue'));
                    break;
                case 'Greater than or equal':
                    component.set('v.conditionTrue', firstField >= secondField );
                    console.log('Condition is : ' + component.get('v.conditionTrue'));
                    break;
                default:
                    component.set('v.conditionTrue', false );
            } 
        } else if(eventParams.changeType === "CHANGED") {
            //re init data if record data changed
            component.find('recordLoader').reloadRecord(true);
            //helper.doInit(component, event, helper);
        } else if(eventParams.changeType === "REMOVED") {
            // record is deleted
        } else if(eventParams.changeType === "ERROR") {
        }
    },
})