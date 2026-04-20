({
    doInit : function(component, event, helper) {
        helper.getUserCountry(component, event, helper);
        //helper.createFakeFacture(component, event, helper);
        var today = $A.localizationService.formatDate(new Date(), "YYYY-MM-DD");
        component.set('v.today', today);
        window.addEventListener('beforeunload', helper.beforeUnloadHandler.bind(helper));
         
    },
    handleInputChange : function(component, event, helper) {
        let inputField = event.target.name;
        let value = event.target.checked;
        component.set("v."+inputField, value);
        // console.log(value, inputField);
        // console.log("Value : ", component.get("v."+inputField));
    },
    handleUploadFinished : function(component, event, helper) {
        //let idReferenceLot = component.get('v.idReferenceLot');
        // if(idReferenceLot){
        //     $A.util.toggleClass(component.find('spinner'), 'slds-hide');
        //     helper.saveInvoice(component, event, helper);
        // }else {
        //     helper.showToast('warning', '', $A.get("$Label.c.LTNG006_CompleteForm"));
        // }
        // Get the list of uploaded files
        var oldFiles = component.get('v.upFiles');
        var uploadedFiles = event.getParam("files");
        // Concat files:
        oldFiles = oldFiles.concat(uploadedFiles);
        // alert("Files uploaded : " + uploadedFiles.length);

        // Get the file name
        // uploadedFiles.forEach(file => console.log(file.name));
        //console.log(uploadedFiles);
        // set the files to aura variable:
        component.set('v.upFiles', oldFiles);
    },
    locationChange : function(component, event, helper){
        let invoicesCreated = component.get('v.invoicesCreated');
        if(!invoicesCreated){
            helper.deleteFakeInvoice(component);
            $A.get("e.force:closeQuickAction").fire();
        }
    },
    saveInvoiceHandle : function(component, event, helper){
        let idReferenceLot = component.get('v.idReferenceLot');
        if(idReferenceLot){
            $A.util.toggleClass(component.find('spinner'), 'slds-hide');
            helper.saveInvoice(component, event, helper);
        }else {
            helper.showToast('warning', '', $A.get("$Label.c.LTNG006_CompleteForm"));
        }
    },
    fireUpload : function(component, event, helper) {
        // console.log('clickmetest');

        var fileUploadCmp = component.find("formFileUploader");

        // Get the actual input element inside the lightning:fileUpload component
        var inputElement = fileUploadCmp.getElement();
        var inputUpload = inputElement.querySelector('input[type="file"]');
        inputUpload && inputUpload.click();
    },    
    handleDeleteFile: function(component, event, helper) {
          
        var index = event.currentTarget.getAttribute('data-index');
        console.log('Index to delete: ', index);
        var documentId = event.currentTarget.getAttribute('data-id');
        console.log('Index to delete: ', index);
        console.log('Document ID to delete: ', documentId);
        var upFiles = component.get("v.upFiles");      
        if (index != null && upFiles.length > index) {
            var fileToDelete = upFiles[index];
            console.log('File to delete: ', fileToDelete);
            component.set("v.fileToDelete", fileToDelete);
            component.set("v.documentIdToDelete", documentId);  
            component.set("v.fileIndexToDelete", index); 
            component.set("v.showCustomToast", true);   
        } else {
            console.error('Invalid index or file not found');
        }
    },

    cancelDelete: function(component, event, helper) {
        component.set("v.showCustomToast", false);
        component.set("v.fileToDelete", null);
        component.set("v.documentIdToDelete", null);
        component.set("v.fileIndexToDelete", null);
    },

    confirmDelete: function(component, event, helper) {
        var documentId = component.get("v.documentIdToDelete");
        var index = component.get("v.fileIndexToDelete");

        if (documentId && index != null) {
            component.set("v.fileToDelete", null);
            component.set("v.documentIdToDelete", null);
            component.set("v.fileIndexToDelete", null);
            helper.deleteFileFromServer(component, documentId, index);    
        } else {
            console.error('No file selected for deletion');
        }
    }
})