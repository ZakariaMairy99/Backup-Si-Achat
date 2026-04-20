({
    
    afterRender: function (component, helper) {
        this.superAfterRender();
        let exit = component.find("exit");
        if(exit){
            exit.focus();
        }
    }
    
})