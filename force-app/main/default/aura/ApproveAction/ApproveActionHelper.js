({
    getreception:function(component){
        var action = component.get('c.getReception');
        action.setParams({
            recordId: component.get("v.recordId")
        });
        action.setCallback(this, function (response) {
            var receptionId = response.getReturnValue();
            component.set("v.receptionId", receptionId);
        })
        $A.enqueueAction(action);
    }
})