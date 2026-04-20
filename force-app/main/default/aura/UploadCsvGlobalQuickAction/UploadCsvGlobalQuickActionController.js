({
    doInit : function(component, event, helper) {
        var flow = component.find("flow");
        var inputVariables = [
            {
                name : "sObjectApiName",
                type : "String",
                value : component.get("v.sObjectApiName")
            }
        ];
        // Start the flow
        flow.startFlow("Upload_CSV_to_any_SObject", inputVariables);
    },

    handleStatusChange : function(component, event, helper) {
        var status = event.getParam("status");
        if (status === "FINISHED" || status === "FINISHED_SCREEN") {
            $A.get("e.force:closeQuickAction").fire();
            $A.get("e.force:refreshView").fire();
        }
    }
})