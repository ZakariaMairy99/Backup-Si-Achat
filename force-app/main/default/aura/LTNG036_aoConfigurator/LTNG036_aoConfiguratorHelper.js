({
    loadData : function(component) {
        let helperRef = this;
        let action = component.get("c.getAOData");
        action.setParams({ recordId: component.get("v.recordId") });

        action.setCallback(this, function(response) {
            if (response.getState() === "SUCCESS") {
                let ao = response.getReturnValue();
                component.set("v.aoRecord", ao);
                component.set("v.detailsDateLocal", helperRef.formatDateTimeForInput(ao ? ao.Date_Limite_Reponse__c : null));
                component.set("v.isReadOnly", helperRef.isReadOnlyMode(ao));

                let categoryAction = component.get("c.getCategoryPicklistValues");
                categoryAction.setCallback(helperRef, function(catResp) {
                    if (catResp.getState() === 'SUCCESS') {
                        component.set("v.categoryOptions", catResp.getReturnValue() || []);
                    }
                });
                $A.enqueueAction(categoryAction);

                // Fetch picklist label/value pairs to build steps array from real data
                let pickAction = component.get("c.getStepPicklistValues");
                pickAction.setCallback(helperRef, function(pickResp) {
                    if (pickResp.getState() === 'SUCCESS') {
                        let list = pickResp.getReturnValue() || [];
                        let pickMap = {};
                        let allSteps = [];
                        
                        // Build steps from actual picklist values
                        // Store steps as objects { value, label } for clarity
                        list.forEach(function(item) {
                            if (item && item.value) {
                                pickMap[item.value] = item.label;
                                allSteps.push({ value: item.value, label: item.label });
                            }
                        });

                        // Keep visualization mode on 4 visible steps, but keep 'Termine' in editable mode.
                        let hiddenSteps = component.get("v.isReadOnly")
                            ? ['Soumissions', 'Comite', 'Approbation', 'Termine']
                            : ['Soumissions', 'Comite', 'Approbation'];

                        // Detect open record type: "Appel d'offres ouvert" (tolerant checks)
                        let isOpenRecordType = false;
                        try {
                            let rt = ao && (ao.RecordType || {});
                            let rtName = (rt && rt.Name) || ao.RecordTypeName || ao.RecordTypeDeveloperName || (rt && rt.DeveloperName) || null;
                            if (rtName && typeof rtName === 'string') {
                                let normalized = rtName.toLowerCase();
                                if (normalized.indexOf('ouvert') !== -1 && normalized.indexOf('appel') !== -1) {
                                    isOpenRecordType = true;
                                }
                                if (rtName === "Appel d'offres ouvert" || rtName === "Appel dâ€\u0092offres ouvert" || rtName === "Appel dâoffres ouvert") {
                                    isOpenRecordType = true;
                                }
                            }
                        } catch (e) {
                            // ignore detection errors
                        }

                        // Debug: Log what we detected for troubleshooting
                        console.log("[AO_Config] isOpenRecordType:", isOpenRecordType);
                        console.log("[AO_Config] ao.RecordType:", ao && ao.RecordType);
                        console.log("[AO_Config] ao.RecordTypeName:", ao && ao.RecordTypeName);

                        // If allSteps now contains objects, compare against their value
                        let visibleSteps = allSteps.filter(function(step) {
                            let val = (typeof step === 'string') ? step : step.value;
                            return hiddenSteps.indexOf(val) === -1;
                        });

                        // If this is an "open" AO type, remove the Invitations step from the visible steps
                        if (isOpenRecordType) {
                            let beforeFilter = visibleSteps.map(function(s) { return s.value || s; });
                            visibleSteps = visibleSteps.filter(function(step) {
                                let val = (typeof step === 'string') ? step : step.value;
                                let label = (typeof step === 'string') ? step : (step.label || pickMap[val] || '');
                                let lblLower = (label || '').toString().toLowerCase();
                                // remove by explicit value or by label containing 'invit'
                                if (val === 'Invitations' || lblLower.indexOf('invit') !== -1) {
                                    return false;
                                }
                                return true;
                            });
                            let afterFilter = visibleSteps.map(function(s) { return s.value || s; });
                            console.log("[AO_Config] Invitations filter - BEFORE:", beforeFilter, " AFTER:", afterFilter);
                        } else {
                            console.log("[AO_Config] NOT an open record type; Invitations step will remain visible");
                        }
                        
                        component.set("v.picklistMap", pickMap);
                        component.set("v.steps", visibleSteps);
                        component.set("v.lastStep", visibleSteps.length ? (visibleSteps[visibleSteps.length - 1].value || visibleSteps[visibleSteps.length - 1]) : null);
                        
                        // Debug: Log the steps to see what values are being used
                        console.log("Steps array built:", allSteps);
                        console.log("Picklist map:", pickMap);
                        
                        // Initialize from saved step (AO stores API value)
                        let currentStep = ao.AO_Process_Step__c || (visibleSteps[0] ? (visibleSteps[0].value || visibleSteps[0]) : null);
                        console.log("Current step from record:", ao.AO_Process_Step__c);
                        console.log("Current step to use:", currentStep);
                        
                        // Validate currentStep is in the valid steps array
                        // Validate currentStep is present in visibleSteps (compare by value)
                        let values = visibleSteps.map(function(s) { return (typeof s === 'string') ? s : s.value; });
                        if (values.indexOf(currentStep) === -1) {
                            console.warn("Current step '" + currentStep + "' not in valid steps. Using first step instead.");
                            currentStep = values[0];
                        }
                        let completedSteps = [];
                        let currentIndex = values.indexOf(currentStep);

                        // In visualization mode, show a fully completed journey.
                        if (component.get("v.isReadOnly") && visibleSteps.length > 0) {
                            currentStep = values[values.length - 1];
                            currentIndex = values.length - 1;
                            completedSteps = values.slice();
                        }
                        
                        // Mark all previous steps as completed
                        if (!component.get("v.isReadOnly")) {
                            for (let i = 0; i < currentIndex; i++) {
                                completedSteps.push(values[i]);
                            }
                        }
                        
                        component.set("v.completedSteps", completedSteps);
                        component.set("v.currentStep", currentStep);
                        
                        // Calculate progress percentage and build enhanced steps
                        helperRef.updateProgress(component);
                        // Vérification du blocage de date
                        helperRef.checkDateLock(component);
                        component.set("v.isLoading", false);
                    } else {
                        component.set("v.isLoading", false);
                    }
                });
                $A.enqueueAction(pickAction);
                return;
            }
            component.set("v.isLoading", false);
        });
        $A.enqueueAction(action);
    },

    checkDateLock : function(component) {
        let ao = component.get("v.aoRecord");
        let currentStep = component.get("v.currentStep");
        let limitValue = ao ? (ao.Date_Limite_Reponse__c || ao.Date_limite_reponse__c) : null;

        if (component.get("v.isReadOnly")) {
            component.set("v.isNextDisabled", false);
            return;
        }
        
        if (currentStep === 'Soumissions' && limitValue) {
            let limitDate = new Date(limitValue);
            let now = new Date();
            
            // Bloquer si la date actuelle est AVANT la date limite
            component.set("v.isNextDisabled", now < limitDate);
        } else {
            component.set("v.isNextDisabled", false);
        }
    },

    saveStep : function(component, newStep) {
        if (component.get("v.isReadOnly")) {
            this.showToast('Information', 'Mode visualisation: modifications desactivees.', 'info');
            return;
        }

        component.set("v.isLoading", true);
        let steps = component.get("v.steps") || [];
        // Normalize newStep to a primitive value if an object was passed
        let newStepVal = (newStep && newStep.value) ? newStep.value : newStep;
        // Business rule: first step is represented by an empty AO_Process_Step__c value
        let firstStepVal = (steps.length > 0) ? ((steps[0] && steps[0].value) ? steps[0].value : steps[0]) : null;
        let stepToPersist = (firstStepVal !== null && newStepVal === firstStepVal) ? null : newStepVal;
        let action = component.get("c.updateStep");
        action.setParams({ 
            recordId: component.get("v.recordId"), 
            newStep: stepToPersist
        });

        action.setCallback(this, function(response) {
            if (response.getState() === "SUCCESS") {
                component.set("v.currentStep", newStep);
                this.updateProgress(component);
                this.checkDateLock(component);
            } else {
                // Show error message
                let errors = response.getError();
                let errorMessage = 'Une erreur s\'est produite';
                if (errors && errors[0] && errors[0].message) {
                    errorMessage = errors[0].message;
                }
                
                let toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    "title": "Erreur",
                    "message": errorMessage,
                    "type": "error",
                    "duration": 3000
                });
                toastEvent.fire();
            }
            component.set("v.isLoading", false);
        });
        $A.enqueueAction(action);
    },

    saveDetails : function(component, done) {
        if (component.get("v.isReadOnly")) {
            this.showToast('Information', 'Mode visualisation: modifications desactivees.', 'info');
            if (done) {
                done(true);
            }
            return;
        }

        let ao = component.get("v.aoRecord") || {};
        component.set("v.isLoading", true);

        let localDate = component.get("v.detailsDateLocal");
        let dateToPersist = localDate ? new Date(localDate).toISOString() : null;

        let action = component.get("c.updateAODetails");
        action.setParams({
            recordId: component.get("v.recordId"),
            description: ao.Description__c,
            category: ao.Category__c,
            dateLimiteReponse: dateToPersist
        });

        action.setCallback(this, function(response) {
            if (response.getState() === "SUCCESS") {
                ao.Date_Limite_Reponse__c = dateToPersist;
                component.set("v.aoRecord", ao);
                if (done) {
                    done(true);
                }
            } else {
                let errors = response.getError();
                let errorMessage = 'Une erreur s\'est produite';
                if (errors && errors[0] && errors[0].message) {
                    errorMessage = errors[0].message;
                }
                this.showToast('Erreur', errorMessage, 'error');
                if (done) {
                    done(false);
                }
            }
            component.set("v.isLoading", false);
        });

        $A.enqueueAction(action);
    },

    formatDateTimeForInput : function(value) {
        if (!value) {
            return null;
        }
        let d = new Date(value);
        if (isNaN(d.getTime())) {
            return null;
        }
        let pad = function(n) {
            return n < 10 ? '0' + n : '' + n;
        };
        return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate()) + 'T' + pad(d.getHours()) + ':' + pad(d.getMinutes());
    },

    isReadOnlyMode : function(ao) {
        if (!ao) {
            return false;
        }

        let status = ao.Status__c;
        let approval = ao.TECH_ApprovalProcessSteps__c;
        return status === 'Publié' && approval && approval.indexOf('"processStatus":"Approuvé(e)"') !== -1;
    },

    showToast : function(title, message, type) {
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            title: title,
            message: message,
            type: type,
            duration: 2500
        });
        toastEvent.fire();
    },

    updateProgress : function(component) {
        let steps = component.get("v.steps") || [];
        let currentStep = component.get("v.currentStep");
        // steps may be objects; find index by value
        let currentIndex = steps.findIndex(function(s) { return (s && s.value ? s.value : s) === currentStep; });
        if (currentIndex < 0) {
            currentIndex = 0;
        }
        
        // Calculate percentage (Don't count 'Termine' in the total)
        // Exclude 'Termine' by value
        let totalSteps = Math.max(0, steps.length - 1);
        if (totalSteps <= 0) {
            component.set("v.progressPercentage", 0);
            this.updateEnhancedSteps(component);
            return;
        }
        let percentage = Math.round((currentIndex / totalSteps) * 100);
        
        component.set("v.progressPercentage", Math.min(percentage, 100));
        
        // Update enhanced steps array with completion data
        this.updateEnhancedSteps(component);
    },

    updateEnhancedSteps : function(component) {
        let steps = component.get("v.steps") || [];
        let completedSteps = component.get("v.completedSteps") || [];
        let currentStep = component.get("v.currentStep");
        let enhancedSteps = [];
        let pickMap = component.get("v.picklistMap") || {};

        // Helper to produce a human-friendly label when picklist label is missing
        let humanize = function(str) {
            if (!str || typeof str !== 'string') return str;
            let s = str.replace(/[_-]+/g, ' ');
            s = s.replace(/([a-z0-9])([A-Z])/g, '$1 $2');
            s = s.replace(/\s+/g, ' ').trim();
            s = s.toLowerCase().split(' ').map(function(w) {
                return w.charAt(0).toUpperCase() + w.slice(1);
            }).join(' ');
            return s;
        };

        steps.forEach(function(step, index) {
            let val = (step && step.value) ? step.value : step;
            let label = (step && step.label) ? step.label : (pickMap[val] || humanize(val));
            enhancedSteps.push({
                name: label,
                value: val,
                index: index,
                isCompleted: completedSteps.indexOf(val) >= 0,
                isCurrent: val === currentStep
            });
        });
        
        component.set("v.enhancedSteps", enhancedSteps);
    }
})