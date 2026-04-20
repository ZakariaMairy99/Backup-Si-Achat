({
    doInit : function(component, event, helper) {
        var action = component.get("c.getUserByCountry");
        action.setCallback(this, function(response){
            if(response.getState() == 'SUCCESS'){
                component.set('v.country', response.getReturnValue());
            }
        });
        $A.enqueueAction(action);
    },
    
    lookupObjectChanged : function(component, event, helper) {
        let val = component.get("v.selectedObjectName");
        let customLookup = component.find('customLookup');
        
        if(customLookup && typeof customLookup.clear === "function") customLookup.clear();

        if(val === 'User'){
            component.set('v.lookupLabel', 'Utilisateur');
            component.set('v.selectedIcon', 'standard:avatar');
        } else if (val === 'Group'){
            component.set('v.lookupLabel', 'Groupe');
            component.set('v.selectedIcon', 'standard:groups');
        }
    },

    submitAction : function(component, event, helper) {
        let type = component.get('v.selectedObjectName');
        let email = component.get('v.emailInput');
        let lookupRecord = component.get('v.selectedLookUpRecord');
        let selectedStep = component.get('v.selectedStep');

        // 1. Check Recipient
        let isRecipientFilled = (type === 'Email') 
            ? (email && email.trim() !== '') 
            : (lookupRecord && lookupRecord.Id);

        // 2. Check if a step in the list was clicked (v.selectedStep)
        let isStepSelected = (selectedStep !== undefined && selectedStep !== null && selectedStep !== '');

        if(!isRecipientFilled) {
            helper.showToast('warning', 'Erreur', 'Veuillez sélectionner un Utilisateur/Groupe ou saisir un Email.');
            return;
        }

        if(!isStepSelected) {
            helper.showToast('warning', 'Erreur', 'Veuillez cliquer sur une étape dans la liste pour définir la position.');
            return;
        }

        // If all good, proceed
        $A.util.removeClass(component.find('spinner'), 'slds-hide');
        helper.addApproval(component, event, helper);
    },

    closeQuickAction : function(component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();
    },
    
    selectedStepStatusChanged : function(component, event, helper) {
        let status = event.getParam("value");
        if(status === 'En cours'){
            component.set('v.where', 'After');
            component.set('v.radioPositionDisabled', true);
        } else {
            component.set('v.radioPositionDisabled', false);
        }
    }
})