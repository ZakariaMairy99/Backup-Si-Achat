({
    doInit : function(component, event, helper) {
        component.set('v.loggedInUser', $A.get("$SObjectType.CurrentUser.Id"));
    },
    handleRecordUpdated : function(component, event, helper) {
        var eventParams = event.getParams();
        if(eventParams.changeType === "LOADED") {
            console.log("Record is loaded successfully.");

            let usersId = [];
            let approvalProcessSteps = component.get('v.simpleRecord.TECH_ApprovalProcessSteps__c');
            if(approvalProcessSteps){
                let approvals = JSON.parse(approvalProcessSteps);
                let steps = approvals.steps;
                if(steps.length == 0){
                    component.set('v.noSteps', true);
                    component.set('v.showEdit', false);
                    component.set('v.showDelete', false);
                    return;
                }

                let loggedInUser = component.get('v.loggedInUser');
                let mode = component.get('v.mode');
                if(mode === 'EDIT'){
                    let showEdit = false;
                    steps.forEach(function(step) {
                        if(step.stepStatus !== 'Approuvé(e)' ){
                            showEdit = true;
                        }
                    });
                    component.set('v.showEdit', showEdit);
                }
                if(mode === 'DELETE'){
                    let showDelete = false;
                    steps.forEach(function(step) {
                        if(loggedInUser == step.createdbyid && step.stepStatus === 'Initiale' ){
                            showDelete = true;
                        }
                    });
                    component.set('v.showDelete', showDelete);
                }
                steps.forEach(function(step) {
                    // Only collect ID if it is a Salesforce User (Email approvers have null ApprovalID)
                    if(step.isUser && step.ApprovalID){
                        usersId.push(step.ApprovalID);
                        //added by HCH
                        if(step.delegatedApprovalId != null && step.delegatedIsUser){
                           usersId.push(step.delegatedApprovalId); 
                        }
                    }
                });
                //debugger;
                component.set('v.approvalProcessSteps', approvalProcessSteps);
                
                component.set('v.status', approvals.processStatus);                
                helper.getUsersImages(component, event, helper, steps, usersId);
            }
            
            
        } else if(eventParams.changeType === "CHANGED") {
            component.find('recordLoader').reloadRecord(true);
        } else if(eventParams.changeType === "ERROR") {
            component.set('v.componentReady', true);
        }
    },
    handleStepSelect: function(component, event, helper){
        let selecteStep = event.getParam("selectedStep");
        if(selecteStep === 'NONE'){
            component.set('v.selectedStepStatus', 'NONE');
        }else{
            let userOrGroupStatus = event.getParam("userOrGroupStatus");
            let userOrGroupName = event.getParam("userOrGroupName");
            component.set('v.selectedStep', selecteStep);
            component.set('v.selectedStepStatus', userOrGroupStatus);
            component.set('v.groupOrUserNameSelected', userOrGroupName);
            console.log('step captured ' + selecteStep);
            let steps = component.get('v.steps');
            steps.forEach(function(step) {
                if(step.orderStep !== selecteStep){
                    step.selected = false;
                }
            });
            component.set('v.steps',steps);
        }
    }
})