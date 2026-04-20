({
    openModal: function(cmp) {
        $A.createComponent(
            "lightning:flow",
            { flowName: "Upload_CSV_to_any_SObject" },
            function(flowCmp, status) {
                if (status === "SUCCESS") {
                    cmp.find("overlay").showCustomModal({
                        header: "Upload CSV",
                        body: flowCmp,
                        showCloseButton: true
                    });

                    flowCmp.startFlow("Upload_CSV_to_any_SObject", [
                        { name: "Sobject", type: "String", value: cmp.get("v.sobjectName") }
                    ]);
                }
            }
        );
    }
})