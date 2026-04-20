({
    handleSuivant : function(component, event, helper) {
        helper.showSpinner(component);
        helper.fireNextUpdateEvent(component, '', null);
    },
    handleUpdateInvoice : function(component, event, helper) {

        let comptable = component.get('v.selectedComptable.Id');
        if(!comptable){
            return;
        }else{
            helper.updateCurrentInvoice(component, event, helper);
        }    
    },
    handlePrevious : function(component, event, helper) {
        helper.showSpinner(component);
        helper.firePreviousUpdateEvent(component);
    },
})