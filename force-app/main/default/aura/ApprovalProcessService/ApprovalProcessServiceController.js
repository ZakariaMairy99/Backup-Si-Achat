({
    getSObjectAPIName: function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.getSObjectAPINameFromId');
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
        //hhfhf
    },
    getApprovalSteps: function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.getApprovalStepsJson');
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
    approveAction: function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.approvProcessAction');
        action.setParams(
            {
                recordId: component.get("v.recordId"),
                comment: component.get("v.comment"),
                isApprove : true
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
    rejectAction: function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.approvProcessAction');
        action.setParams(
            {
                recordId: component.get("v.recordId"),
                comment: component.get("v.comment"),
                isApprove : false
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
    submitAction: function(component, event, helper) {
        //debugger;
        var params = event.getParam('arguments');        
        var action = component.get('c.submitProcessAction');
        action.setParams(
            {
                recordId: component.get("v.recordId"),
                comment: component.get("v.comment")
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
    addAprovalAction: function(component, event, helper) {
        helper.hlpAddApprover(component);
    },
    validateApprovalActionC: function(component, event, helper) {
        //debugger;
        helper.validateApprovalActionHelper(component, event, helper);
    },
    CheckLineAssetOrChargeType:function(component, event, helper) {
        //debugger;
        helper.CheckLineAssetOrChargeType(component, event, helper);
    },
    validateInitApprovalActionC: function(component, event, helper) {
        helper.validateInitApprovalActionHelper(component, event, helper);
    },
    validateobjectApprovalActionC: function(component, event, helper) {
        helper.validateobjectApprovalActionHelper(component, event, helper);
    },
    //debut -aniss
    getNumberOfFilesAction: function(component, event, helper) {
        helper.getNumberOfFilesActionHelper(component, event, helper);
    },
    checkRequiredFieldsAction: function(component, event, helper) {
        helper.checkRequiredFieldsActionHelper(component, event, helper);
    },
    checkAmountBCRelatedToInvoicesAction: function(component, event, helper) {
        helper.checkAmountBCRelatedToInvoicesHelper(component, event, helper);
    },
    //fin
    //debut -Laila
    CheckFilesByRecordIdAction: function(component, event, helper) {
        helper.CheckFilesByRecordIdActionHelper(component, event, helper);
    },
    checkFieldsValuesAction: function(component, event, helper) {
        helper.checkFieldsValuesActionHelper(component, event, helper);
    },
    getTotalAmountTTcAction: function(component, event, helper) {
        helper.geTotalAmountTTcActionHelper(component, event, helper);
    },
    getPurchaseOrderRecordTypeByIdAction: function(component, event, helper) {
        helper.getPurchaseOrderRecordTypeByIdActionHelper(component, event, helper);
    }
    //fin
})