({
    openModal : function(component, event, helper) {
        $A.createComponent(
            "lightning:flow",
            {
                "aura:id": "flow",
                "onstatuschange": component.getReference("c.onStatusChange")
            },
            function(flowCmp, status) {
                if (status === "SUCCESS") {
                    component.find("overlayLib").showCustomModal({
                        header: "Upload CSV",
                        body: flowCmp,
                        showCloseButton: true,
                        cssClass: "slds-modal_large"
                    });

                    // START FLOW WITH PARAM
                    flowCmp.startFlow("Upload_CSV_to_any_SObject", {
                        sobjectName: component.get("v.sobjectName")
                    });
                }
            }
        );
    },
});