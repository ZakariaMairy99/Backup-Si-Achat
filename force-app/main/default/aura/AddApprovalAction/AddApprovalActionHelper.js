({
    hlpDoInit : function(component) {
        var action = component.get('c.getApprovalStepsJson');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        
        action.setCallback(this, function(a) {
            debugger;
            var response = a.getReturnValue();
            //var spinnerMain =  component.find("Spinner");
            if(response != null){
                component.set("v.jsonWrap", response);
            }else{
                //component.set("v.Message", "Aucun fichier trouvé");
            }
            // $A.util.addClass(spinnerMain, "slds-hide");
        });
        $A.enqueueAction(action); 
    },
    hlpApprovActions : function(component, actionName) {
        var action = component.get('c.approvProcessAction');      
        action.setParams({
            recordId: component.get("v.recordId"),
            actionName: actionName
        });
        action.setCallback(this, function(a) {
            debugger;
            var response = a.getReturnValue();
            //var spinnerMain =  component.find("Spinner");
            if(response != null){
                $A.get('e.force:refreshView').fire();
            }else{
                //component.set("v.Message", "Aucun fichier trouvé");
            }
            // $A.util.addClass(spinnerMain, "slds-hide");
        });
        $A.enqueueAction(action);  
    },
    hlpAddApprover : function(component) {
        debugger;
        var jsonWrap = component.get("v.jsonWrap");
        var step = new Object();
        step.ApprovalName = 'Hassan Boussif';
        step.isUser = true;
        step.IsObservator= true;

        debugger;
        jsonWrap.steps.splice( 3, 0, step );
        component.set("v.jsonWrap",jsonWrap);
        var action = component.get('c.addApprover');      
        action.setParams({
            recordId: component.get("v.recordId"),
            jsonWrap: component.get("v.jsonWrap") 
        });
        action.setCallback(this, function(a) {
            debugger;
            var response = a.getReturnValue();
            //var spinnerMain =  component.find("Spinner");
            if(response != null){
                //$A.get('e.force:refreshView').fire();
            }else{
                //component.set("v.Message", "Aucun fichier trouvé");
            }
            // $A.util.addClass(spinnerMain, "slds-hide");
        });
        $A.enqueueAction(action); 
    }
})