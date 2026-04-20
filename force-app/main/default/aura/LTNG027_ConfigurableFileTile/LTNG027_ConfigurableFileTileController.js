({
    handleUploadFinished: function(component, event, helper) {
        const uploadedFiles = event.getParam("files");
        
        if (uploadedFiles && uploadedFiles.length > 0) {
            // Add to existing uploaded files
            const existingFiles = component.get("v.uploadedFiles") || [];
            const updatedFiles = existingFiles.concat(uploadedFiles);
            component.set("v.uploadedFiles", updatedFiles);
            
            // Fire event to parent component
            const filesUploadedEvent = component.getEvent("filesuploaded");
            filesUploadedEvent.setParams({
                categoryName: component.get("v.category.name"),
                uploadedFiles: uploadedFiles
            });
            filesUploadedEvent.fire();
        }
    },
    
    handleDeleteFile: function(component, event, helper) {
        const documentId = event.getSource().get("v.value");
        const uploadedFiles = component.get("v.uploadedFiles") || [];
        
        const updatedFiles = uploadedFiles.filter(file => file.documentId !== documentId);
        component.set("v.uploadedFiles", updatedFiles);
        
        // TODO: Optionally call Apex to delete ContentDocumentLink
    }
})