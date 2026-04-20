({
    getUserOrGrp: function (component, event, helper) {
        var action = component.get('c.getUserOrGrpById');
        action.setParams(
            {
                recordId: component.get("v.idUser"),
                objectApi: component.get("v.editType")
            });

        action.setCallback(this, function (actionResult) {
            var statut = actionResult.getState();
            if (statut === "SUCCESS") {
                let data = actionResult.getReturnValue();
                if (data && data[0]) {
                    console.error(JSON.stringify(data[0]));
                    component.set("v.userOrGrpRecord", data[0]);
                } else {
                    component.set("v.showPill", false);
                }
            } else if (statut === "ERROR") {
                // Process error returned by server
                helper.handleErrors(actionResult.getError());
            }
            else {
                console.error("AUTRE ERROR");
                // Handle other reponse states
            }
        });
        $A.enqueueAction(action);
    },
    getAbsenceList: function (component, event, helper) {
        var action = component.get('c.getPlannedAndInProgressAbsencesByCurrUserId');
        action.setCallback(this, function (actionResult) {
            var statut = actionResult.getState();
            if (statut === "SUCCESS") {
                let data = actionResult.getReturnValue();
                if (data) {
                    let listAbsc = [];
                    let listAbscPrevu = [];
                    for (let i = 0; i < data.length; i++) {
                        listAbsc.push({ 'label': 'du ' + data[i]["StartDate__c"] + ' au ' + data[i]["EndDate__c"], 'value': data[i]["Id"] });
                        if (data[i]["Status__c"] == 'Prévue') {
                            listAbscPrevu.push({ 'label': 'du ' + data[i]["StartDate__c"] + ' au ' + data[i]["EndDate__c"], 'value': data[i]["Id"] });
                        }
                    }
                    component.set("v.allAbsences", data);
                    component.set("v.listAbsences", listAbsc);
                    component.set("v.listAbsencesPrevue", listAbscPrevu);
                }
            } else if (statut === "ERROR") {
                // Process error returned by server
                helper.handleErrors(actionResult.getError());
            }
            else {
                console.error("AUTRE ERROR");
                // Handle other reponse states
            }
        });
        $A.enqueueAction(action);
    },
    getUser : function(component, event, helper){
        var action = component.get('c.getLoggedInUser');
		action.setCallback(this, function(response) {
            if(response.getState() === 'SUCCESS') {
                let user = response.getReturnValue();
                console.log(user);
                component.set('v.connectedUser',user);
                helper.getAbsenceList(component, event, helper);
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
    submitNewAbsence: function (component, event, helper) {
        console.log('helper submitNewAbsence');
        let absenceObj = component.get("v.newAbsence");
        console.log(JSON.stringify(absenceObj));
        var action = component.get('c.createAbsence');
        action.setParams(
            {
                newAbsence: absenceObj
            });

        action.setCallback(this, function (actionResult) {
            var statut = actionResult.getState();
            if (statut === "SUCCESS") {
                component.set("v.selectedObjectName",'User');
                let objInitial = {
                    'sobjectType': 'Absence__c',
                    'IsUser__c': true,
                    'UserIdOrGroupId__c': '',
                    'DelegatedUser__c': '',
                    'DelegatedGroup__c': '',
                    'StartDate__c': null,
                    'EndDate__c': null,
                    'Comment__c': ''
                };
                component.set("v.newAbsence", objInitial);

                helper.getAbsenceList(component, event, helper);
                helper.handleSuccess("Enregistrement est créé avec succès!");
            } else if (statut === "ERROR") {
                // Process error returned by server
                helper.handleErrors(actionResult.getError());
            }
            else {
                console.error("AUTRE ERROR");
                // Handle other reponse states
            }
        });
        $A.enqueueAction(action);
    },
    submitAbsenceEdited: function (component, event, helper) {
        console.log('helper submitAbsenceEdited');
        let absenceObj = component.get("v.editRecordAbsence");
        console.log(JSON.stringify(absenceObj));

        var action = component.get('c.updateAbsence');
        action.setParams(
            {
                absence: absenceObj
            });

        action.setCallback(this, function (actionResult) {
            var statut = actionResult.getState();
            if (statut === "SUCCESS") {
                helper.getAbsenceList(component, event, helper);
                component.set("v.isEditAbsence", false);
                component.set("v.isEditAbsence", true);
                component.set("v.showEditForm", false);
                helper.handleSuccess("Enregistrement est modifié avec succès!");
            } else if (statut === "ERROR") {
                // Process error returned by server
                helper.handleErrors(actionResult.getError());
            }
            else {
                console.error("AUTRE ERROR");
                // Handle other reponse states
            }
        });
        $A.enqueueAction(action);
    },
    submitAbsenceDeleted: function (component, event, helper) {
        console.log('helper submitAbsenceDeleted');
        let absenceObj = component.get("v.editRecordAbsence");
        console.log(JSON.stringify(absenceObj));

        var action = component.get('c.deleteAbsence');
        action.setParams(
            {
                absence: absenceObj
            });

        action.setCallback(this, function (actionResult) {
            var statut = actionResult.getState();
            if (statut === "SUCCESS") {
                helper.getAbsenceList(component, event, helper);
                component.set("v.isDeleteAbsence", false);
                component.set("v.isDeleteAbsence", true);
                component.set("v.showDeleteForm", false);
                helper.handleSuccess("Enregistrement est supprimé avec succès!");
            } else if (statut === "ERROR") {
                // Process error returned by server
                helper.handleErrors(actionResult.getError());
            }
            else {
                console.error("AUTRE ERROR");
                // Handle other reponse states
            }
        });
        $A.enqueueAction(action);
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
    handleSuccess: function (message) {
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Success!",
            "type": 'success',
            "message": message
        });
        toastEvent.fire();
    },
    dateToStringConv: function (date) {
        return date.getFullYear() + '-' + (date.getMonth() + 1) + "-" + date.getDate();
    }
})