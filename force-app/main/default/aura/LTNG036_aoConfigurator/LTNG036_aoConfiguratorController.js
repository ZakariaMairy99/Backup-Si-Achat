({
    doInit : function(component, event, helper) {
        helper.loadData(component);
    },

    handleNext : function(component, event, helper) {
        // Move to next step directly
        let steps = component.get("v.steps") || [];
        let values = steps.map(function(s) { return (s && s.value) ? s.value : s; });
        let currentStep = component.get("v.currentStep");
        let currentIndex = values.indexOf(currentStep);
        if (currentIndex < 0) { currentIndex = 0; }
        let nextStep = currentIndex < values.length - 1 ? values[currentIndex + 1] : null;

        // In visualization mode, navigate locally without persisting step changes.
        if (component.get("v.isReadOnly")) {
            if (nextStep) {
                component.set("v.currentStep", nextStep);
                helper.updateProgress(component);
                helper.checkDateLock(component);
            }
            return;
        }

        if (!nextStep) {
            return;
        }

        let proceedToNext = function() {
            // Mark current step as completed if not already
            let completedSteps = component.get("v.completedSteps") || [];
            if (!completedSteps.includes(currentStep) && currentStep !== 'Termine') {
                completedSteps.push(currentStep);
                component.set("v.completedSteps", completedSteps);
                helper.updateEnhancedSteps(component);
            }

            helper.saveStep(component, nextStep);
        };

        // Auto-save details before moving to next step
        if (currentStep === 'Details_AO') {
            helper.saveDetails(component, function(success) {
                if (success) {
                    proceedToNext();
                }
            });
            return;
        }
        
        proceedToNext();
    },

    handlePrevious : function(component, event, helper) {
        let steps = component.get("v.steps") || [];
        let values = steps.map(function(s) { return (s && s.value) ? s.value : s; });
        let currentIndex = values.indexOf(component.get("v.currentStep"));

        if (component.get("v.isReadOnly")) {
            if (currentIndex > 0) {
                component.set("v.currentStep", values[currentIndex - 1]);
                helper.updateProgress(component);
                helper.checkDateLock(component);
            }
            return;
        }

        if (currentIndex > 0) {
            helper.saveStep(component, values[currentIndex - 1]);
        }
    },

    resetProcess : function(component, event, helper) {
        if (component.get("v.isReadOnly")) {
            helper.showToast('Information', 'Mode visualisation: modifications desactivees.', 'info');
            return;
        }

        let steps = component.get("v.steps") || [];
        let firstStep = (steps[0] && steps[0].value) ? steps[0].value : steps[0];
        
        component.set("v.completedSteps", []);
        helper.updateEnhancedSteps(component);
        helper.saveStep(component, firstStep);
        
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Processus Réinitialisé",
            "message": "Vous êtes retourné à la première étape",
            "type": "info",
            "duration": 2000
        });
        toastEvent.fire();
    },

    completeProcess : function(component, event, helper) {
        if (component.get("v.isReadOnly")) {
            helper.showToast('Information', 'Mode visualisation: modifications desactivees.', 'info');
            return;
        }

        // Trigger completion event
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Succès",
            "message": "Votre Appel d'Offre a été complété avec succès!",
            "type": "success",
            "duration": 3000
        });
        toastEvent.fire();
    },

    handleDescriptionChange : function(component, event, helper) {
        // Update aoRecord.Description__c when rich text input loses focus
        try {
            var source = event.getSource ? event.getSource() : null;
            var value = null;
            if (source && source.get) {
                value = source.get('v.value');
            } else if (event.getParam) {
                value = event.getParam('value');
            }
            var ao = component.get('v.aoRecord') || {};
            ao.Description__c = value;
            component.set('v.aoRecord', ao);
        } catch (e) {
            // silent
        }
    }

})