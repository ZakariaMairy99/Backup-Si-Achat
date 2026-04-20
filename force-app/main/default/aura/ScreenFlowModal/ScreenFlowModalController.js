({
    openFlowModal : function(cmp, event, helper) {
        $A.createComponent(
            "lightning:flow",
            {
                "flowName": cmp.get("v.flowName"),
                "onstatuschange": cmp.getReference("c.closeModal")
            },
            function(flowCmp, status) {
                if(status === "SUCCESS") {
                    cmp.find("overlay").showCustomModal({
                        header: "My Flow Modal",
                        body: flowCmp,
                        showCloseButton: true,
                        cssClass: "slds-modal_large"
                    });
                }
            }
        );
    },
    
    closeModal: function(cmp, event) {
        cmp.find("overlay").notifyClose();
    }
})