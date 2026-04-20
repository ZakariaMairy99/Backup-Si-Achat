({

    unrender : function(component, helper) {
        this.superUnrender();
        let invoicesCreated = component.get('v.invoicesCreated');
        if(!invoicesCreated){
            helper.deleteFakeInvoice(component);
        }
    },

})