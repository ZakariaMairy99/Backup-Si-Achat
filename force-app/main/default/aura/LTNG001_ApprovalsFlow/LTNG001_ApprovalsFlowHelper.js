({
    getUsersImages : function(component, event, helper, steps, usersId) {
        var action = component.get('c.getUsersbyIds');
        action.setParams({
            usersId : usersId
        });
        action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let result = response.getReturnValue();
                component.set('v.mapUsers', result);
                let mSteps = [];
                steps.forEach(function(step) {
                    
                    // Logic to detect Email Approver: isUser=true but ID is null
                    let isActuallyEmail = (step.isUser && !step.ApprovalID);

                    if(step.isUser && !isActuallyEmail){
                        //added by HCH
                        if(step.delegatedApprovalId != null){
                            if(step.delegatedIsUser){
                                mSteps.push({
                                    id : step.delegatedApprovalId,
                                    isUser : step.delegatedIsUser,
                                    isEmail : false,
                                    isObservator : step.IsObservator,
                                    name :  'Délégué(e): ' + step.delegatedApprovalName+'\n de:'+step.ApprovalName,
                                    imgUrl : result[step.delegatedApprovalId].SmallPhotoUrl,
                                    status : step.stepStatus,
                                    selected : false,
                                    orderStep : step.orderStep,
                                    createdById : step.createdbyid,
                                    role : step.role
                                });
                            }else{
                                mSteps.push({
                                    id : step.delegatedApprovalId,
                                    isUser : step.delegatedIsUser,
                                    isEmail : false,
                                    isObservator : step.IsObservator,
                                    name :  'Délégué(e): '+step.delegatedApprovalName+'\n de:'+step.ApprovalName,
                                    status : step.stepStatus,
                                    orderStep : step.orderStep,
                                    createdById : step.createdbyid,
                                    role : step.role
                                });     
                            }   
                        }else{
                            mSteps.push({
                                id : step.ApprovalID,
                                isUser : step.isUser,
                                isEmail : false,
                                isObservator : step.IsObservator,
                                name :  step.ApprovalName,
                                imgUrl : result[step.ApprovalID] ? result[step.ApprovalID].SmallPhotoUrl : '',
                                status : step.stepStatus,
                                selected : false,
                                orderStep : step.orderStep,
                                createdById : step.createdbyid,
                                role : step.role
                            });
                        }
                    } else if (isActuallyEmail) {
                        // NEW BRANCH: Handle External Email Approvers
                        mSteps.push({
                            id : null,
                            isUser : false,
                            isEmail : true,
                            isObservator : step.IsObservator,
                            name : step.ApprovalName,
                            status : step.stepStatus,
                            selected : false,
                            orderStep : step.orderStep,
                            createdById : step.createdbyid,
                            role : step.role
                        });
                    } else {
                        // GROUP LOGIC
                        mSteps.push({
                            id : step.ApprovalID,
                            isUser : step.isUser,
                            isEmail : false,
                            isObservator : step.IsObservator,
                            name :  step.ApprovalName,
                            status : step.stepStatus,
                            orderStep : step.orderStep,
                            createdById : step.createdbyid,
                            role : step.role
                        });
                    }
                });
                component.set('v.steps', mSteps);
                component.set('v.componentReady', true);
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
            }
        });
        $A.enqueueAction(action);
    },
    handleErrors: function (errors) {
        let toastParams = {
            mode:"sticky",
            title: "Erreur",
            message: errors, 
            type: "error"
        };
        if (errors && Array.isArray(errors) && errors.length > 0) {
            toastParams.message = errors[0].message;
        }
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams(toastParams);
        toastEvent.fire();
    }
})