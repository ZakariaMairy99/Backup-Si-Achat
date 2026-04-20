({
    showToast : function(type, title, message){
        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "type": type,
            "title": title,
            "message": message
        });
        toastEvent.fire();
    },
    createFakeFacture : function(component, event, helper){
        var action = component.get('c.createFakeInvoice');
        let self = this;
        action.setCallback(self, function(response) {
            if(response.getState() === 'SUCCESS') {
                let result = response.getReturnValue();
                if(result !== ''){
                    component.set('v.fakeInvoiceId', result);
                }else{
                    self.showToast('error', 'Erreur', $A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
                }
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
            }else{
                self.showToast('error', 'Erreur', $A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
            }
            $A.util.toggleClass(component.find('spinner'), 'slds-hide');
        });
        $A.enqueueAction(action);
    },
    saveInvoice : function(component, event, helper){
        var action = component.get('c.createInvoices');
        // alert("1");
        action.setParams({
            fakeRecordId    :   component.get('v.fakeInvoiceId'),
            lotName         :   component.get('v.idReferenceLot'),
            isCaisseInvoice :	component.get('v.isCaisseInvoice')
        });
        let self = this;
        // alert("2");
        action.setCallback(self, function(response) {
            // alert("3");
            if(response.getState() === 'SUCCESS') {
                // alert("4");

                let result = response.getReturnValue();
                console.error('-------------------Invoices-----------------------');
                console.log(result);
                // alert("5");

                if(result.length > 0){
                    self.showToast('success', '' , result.length + ' facture(s) créée(s) ');
                    component.set('v.invoicesCreated', true);
                }else {
                    self.showToast('error', 'Erreur', $A.get("$Label.c.LTNG010_InvoiceNotCreated"));
                }
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
            }else{
                self.showToast('error', 'Erreur', $A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
            }
            $A.util.toggleClass(component.find('spinner'), 'slds-hide');
            $A.get("e.force:closeQuickAction").fire();
        });
        $A.enqueueAction(action);
    },
    deleteFakeInvoice : function(component){
        var action = component.get('c.deleteInvoice');
        action.setParams({
            fakeInvoiceId : component.get('v.fakeInvoiceId')
        });
        let self = this;
        action.setCallback(self, function(response) {
            if(response.getState() === 'SUCCESS') {
                let result = response.getReturnValue();
                if(result !== false){
                    console.log('fake deleted');
                }else{
                    //self.showToast('error', 'Erreur', 'Veuillez contacter votre administrateur');
                }
            }else{
                //self.showToast('error', 'Erreur', 'Veuillez contacter votre administrateur');
            }
            $A.util.toggleClass(component.find('spinner'), 'slds-hide');
        });
        $A.enqueueAction(action);
    },
    getUserCountry : function(component, event, helper){
        var action = component.get('c.getLoggedInUser');
		action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let user = response.getReturnValue();
                
                component.set('v.showInvoiceType', true);
                if(user.Country__c === "MA"){
                    if(user.Profile.Name === 'SI_Achat_Trésorier'){
                        component.set('v.isCaisseInvoice', true);
                    	component.set('v.isCaisseDisabled', true);
                    }else if(user.Profile.Name === 'SI_Achat_BureauOrdre'){
                        component.set('v.isCaisseInvoice', false);
                    	component.set('v.isCaisseDisabled', true);
                    }
                }else{//CIMA
                    if(user.Profile.Name === 'SI_Achat_Comptable_CIMA'){
                        component.set('v.isCaisseDisabled', false);
                    }
                }
                component.set('v.componentReady', true);
                helper.createFakeFacture(component, event, helper);
            }else if(response.getState() === "ERROR"){
                helper.handleErrors(response.getError());
                helper.hideSpinner(component);
            }else{
                helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
                helper.hideSpinner(component);
            }
        });
        $A.enqueueAction(action);
    },
    beforeUnloadHandler : function(component, event, helper) {

        let invoicesCreated = component.get('v.invoicesCreated');
        if(!invoicesCreated){
            helper.deleteFakeInvoice(component);
            $A.get("e.force:closeQuickAction").fire();
        }
    },
    handleErrors: function (errors) {
        // Configure error toast
        let toastParams = {
            mode:"sticky",
            title: "Erreur",
            message: errors, // Default error message
            type: "error"
        };
        // Pass the error message if any
        if (errors && Array.isArray(errors) && errors.length > 0) {
            toastParams.message = errors[0].message;
        }
        // Fire error toast
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams(toastParams);
        toastEvent.fire();
    },

    deleteFileFromServer: function(component, documentId, index) {
        var action = component.get("c.deleteFile");
        action.setParams({
            documentId: documentId
        });

        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                console.log("File deleted from Salesforce: " + documentId);
                var upFiles = component.get("v.upFiles");
                upFiles.splice(index, 1);
                component.set("v.upFiles", upFiles);
                var toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    "title": "Success!",
                    "message": "Le fichier est supprimé avec succés",
                    "type": "success"
                });
                toastEvent.fire();
            } else {
                console.error("Failed to delete file: " + response.getError());
            }
        });

        $A.enqueueAction(action);
    }
})