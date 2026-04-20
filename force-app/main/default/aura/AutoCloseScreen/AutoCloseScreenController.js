({
    invokeRedirect: function(component, event, helper) {
        
        // 1. Get Inputs
        const recordId = component.get("v.recordId");
        const message = component.get("v.message") || "Operation completed successfully.";
        const variant = component.get("v.variant") || "success";

        // 2. Show Toast
        // The toast persists even after navigation occurs
        const toastEvent = $A.get("e.force:showToast");
        if (toastEvent) {
            toastEvent.setParams({
                "title": variant.charAt(0).toUpperCase() + variant.slice(1),
                "message": message,
                "type": variant,
                "mode": "dismissible"
            });
            toastEvent.fire();
        }

        // 3. Handle Navigation
        if (recordId) {
            // If we have an ID, redirect to that record
            const navEvt = $A.get("e.force:navigateToSObject");
            navEvt.setParams({
                "recordId": recordId,
                "slideDevName": "detail"
            });
            navEvt.fire();
        } else {
            // If NO ID was provided (fallback), just finish the flow normally
            const navigate = component.get("v.navigateFlow");
            if (navigate) {
                navigate("FINISH");
            }
        }
    }
})