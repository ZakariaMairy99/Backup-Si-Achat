({
    doInit: function (component, event, helper) {
        helper.getTableFieldSet(component, event, helper);
        helper.getFieldSetToDisplayInView(component, event, helper);
    },

	recUpdatedEvent: function(cmp,event,helper) {
		var act = cmp.get("v.selectedId");
		//console.log(act);  //returns Account object
	},

    getTableFieldSet: function (component, event, helper) {
        var action = component.get("c.getFieldSet"); 
        action.setParams({
            sObjectName: component.get("v.sObjectName"),
            fieldSetName: component.get("v.fieldSetName")
        });

        action.setCallback(this, function (response) {
            var fieldSetObj = JSON.parse(response.getReturnValue());
            component.set("v.fieldSetValues", fieldSetObj);
            //console.error("//////////////////////////////");
            //console.log('list of list values fieldSetObj' + JSON.stringify(fieldSetObj));
            helper.getTableRows(component, event, helper);
        })
        $A.enqueueAction(action);	
    },

    getFieldSetToDisplayInView : function (component, event, helper) {
        var action = component.get("c.getFieldSet");
        action.setParams({
            sObjectName: component.get("v.sObjectName"),
            fieldSetName: component.get("v.fieldSetNameInPreview")
        });

        action.setCallback(this, function (response) {
            var fieldSetObj = JSON.parse(response.getReturnValue());
            component.set("v.fieldSetValuesToDisplay", fieldSetObj);
        })
        $A.enqueueAction(action);	
    },
 
    getTableRows: function (component, event, helper) {
        var action = component.get("c.getRecords");
        var fieldSetValues = component.get("v.fieldSetValues");
        var setfieldNames = new Set();
        for (var c = 0, clang = fieldSetValues.length; c < clang; c++) {
            if (!setfieldNames.has(fieldSetValues[c].name)) {
                setfieldNames.add(fieldSetValues[c].name);
                if (fieldSetValues[c].type == 'REFERENCE') {
                    if (fieldSetValues[c].name.indexOf('__c') == -1) {
                        setfieldNames.add(fieldSetValues[c].name.substring(0, fieldSetValues[c].name.indexOf('Id')) + '.Name');
                    } else {
                        setfieldNames.add(fieldSetValues[c].name.substring(0, fieldSetValues[c].name.indexOf('__c')) + '__r.Name');
                    }
                }
            }
        }
        var arrfieldNames = [];
        setfieldNames.forEach(v => arrfieldNames.push(v));
        //console.log(arrfieldNames);
        action.setParams({
            sObjectName: component.get("v.sObjectName"),
            parentFieldName: component.get("v.parentFieldName"),
            parentRecordId: component.get("v.parentRecordId"),
            fieldNameJson: JSON.stringify(arrfieldNames)
        });
        action.setCallback(this, function (response) {
            //console.error("//////////////////////////////");
            //console.log('list des recordTable');
            //console.log(list);
            var state = response.getState();
            if (state === "SUCCESS") {
                var list = JSON.parse(response.getReturnValue());
                component.set("v.tableRecords", list);
            }else{
                console.error("autre erreur in getTableRows function !! ");
            }
        });
        //debugger;
        $A.enqueueAction(action);
    },

    handleErrors: function (errors) {
        // Configure error toast
        let toastParams = {
            title: "Error",
            message: "Unknown error", // Default error message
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
    },

    handleSuccess: function (message) {
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Success!",
            "type": 'success',
            "message": message
        });
        toastEvent.fire();
    },
})