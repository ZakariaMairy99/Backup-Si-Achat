({
    invoke : function(component, event, helper) {
        // Get the ID passed from the Flow
        var recordId = component.get("v.recordId");
        
        if (recordId) {
            /**
             * We construct the standard Lightning URL.
             * By using 'replace', we ensure the user cannot click 'Back' to return to the Flow.
             * Note: 'RelatedRecord' is a placeholder; Salesforce resolves the object type automatically.
             */
            window.location.replace('/lightning/r/RelatedRecord/' + recordId + '/view');
        } else {
            // Fallback only if no ID is present
            window.location.reload();
        }
    }
})