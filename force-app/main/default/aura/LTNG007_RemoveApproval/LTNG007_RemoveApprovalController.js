({
    closeQuickAction : function(component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();
    },
    submitAction : function(component, event, helper) {
        
        let selectedStep = component.get('v.selectedStep');
        if( selectedStep !== '' && selectedStep !== null && selectedStep !== undefined){
            $A.util.toggleClass(component.find('spinner'), 'slds-hide');
            console.error('-------------------- Approval ----------------');
            helper.deleteApprover(component, event, helper);
        }else{
            helper.showToast('warning', '', $A.get("$Label.c.LTNG006_CompleteForm"));
        }
    },
})