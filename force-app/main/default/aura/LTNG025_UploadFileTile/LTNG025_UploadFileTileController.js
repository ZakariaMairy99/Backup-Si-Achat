({
    previewFile : function(component, event, helper) {
        $A.get('e.lightning:openFiles').fire({
            recordIds: [component.get('v.file.contentDocumentId')]
        });
    },

    fileUploadFinish : function(component, event, helper) {
        helper.renameFile(component, event, helper);
    },

    deleteFile : function(component, event, helper) {
        if(confirm("Êtes-vous sûr de vouloir supprimer ce fichier ?")) {
            helper.deleteFile(component);
        }
    }
})