({
    previewFile : function(component, event, helper) {
        //alert(JSON.stringify(component.get('v.file')));
        //component.set('v.fileLabel', component.get('v.file.fileLabel'));
        $A.get('e.lightning:openFiles').fire({
            recordIds: [component.get('v.file.contentDocumentId')]
        });
       
    },
    fileUploadFinish : function(component, event, helper) {
        helper.renameFile(component, event, helper);
    }
})