({
   validateApprovalActionHelper: function(component, event, helper) {
        debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.validateApprovalAction');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            debugger;debugger;
            var state = response.getState();
            if (state === "SUCCESS") {
                debugger;
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    validateInitApprovalActionHelper: function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.validateInitApprovalAction');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            //debugger;
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    CheckLineAssetOrChargeType : function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.checkLineAssetOrChargeType');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) { 
            //debugger;
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },

    validateobjectApprovalActionHelper: function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.validateobjectApprovalAction');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) { 
            //debugger;
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },

    //debut -aniss
    getNumberOfFilesActionHelper: function(component, event, helper) {
        var params = event.getParam('arguments');        
        var action = component.get('c.getNumberOfFilesByRecordId');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    checkRequiredFieldsActionHelper: function(component, event, helper) {
        var params = event.getParam('arguments');        
        var action = component.get('c.checkRequiredFields');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    checkAmountBCRelatedToInvoicesHelper: function(component, event, helper) {
        var params = event.getParam('arguments');        
        var action = component.get('c.checkAmountBCRelatedToInvoices');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    //fin
    
    //debut -Laila
    CheckFilesByRecordIdActionHelper: function(component, event, helper) {
        var params = event.getParam('arguments');        
        var action = component.get('c.CheckFilesByRecordId');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    checkFieldsValuesActionHelper: function(component, event, helper) {
        var params = event.getParam('arguments');        
        var action = component.get('c.checkFieldsValues');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    geTotalAmountTTcActionHelper: function(component, event, helper) {
        var params = event.getParam('arguments');        
        var action = component.get('c.getToTalAmountOfTTC');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    
    getPurchaseOrderRecordTypeByIdActionHelper: function(component, event, helper) {
        var params = event.getParam('arguments');        
        var action = component.get('c.getPurchaseOrderRecordTypeById');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                params.callback(null, response.getReturnValue());
            }else{
                params.callback(response.getError());
            }
        });
        $A.enqueueAction(action);
    }
    
    //fin
})