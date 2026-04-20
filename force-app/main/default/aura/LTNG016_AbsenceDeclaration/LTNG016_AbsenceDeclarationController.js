({
	doInit: function (component, event, helper) {
        helper.getUser(component, event, helper);
	},
	lookupObjectChanged: function (component, event, helper) {
		console.log('lookupObjectChanged');
		let curentValue = event.getParam("value");
		let customLookup = component.find('customLookup');
		
		// customLookup.clear();
	
		if (curentValue == 'User') {
			component.set('v.lookupLabel', 'Utilisateur');
			component.set('v.selectedIcon', 'standard:avatar');
			component.set('v.newAbsence.IsUser__c', true);
		} else {
			component.set('v.lookupLabel', 'Groupe');
			component.set('v.selectedIcon', 'standard:groups');
			component.set('v.newAbsence.IsUser__c', false);
		}
	},
	editTypeChanged: function (component, event, helper) {
		console.log('editTypeChanged');
		let curentValue = event.getParam("value");
		let customLookup = component.find('customLookup');
		if (customLookup !== undefined) {
			customLookup.clear();
		}
		if (curentValue === 'User') {
			component.set('v.lookupLabel', 'Utilisateur');
			component.set('v.selectedIcon', 'standard:avatar');
			component.set('v.editRecordAbsence.IsUser__c', true);
		} else {
			component.set('v.lookupLabel', 'Groupe');
			component.set('v.selectedIcon', 'standard:groups');
			component.set('v.editRecordAbsence.IsUser__c', false);
		}
	},
	onChangeTypeOfModif: function (component, event, helper) {
		console.log("onChangeTypeOfModif");
		let type = event.getSource().get("v.value");
		console.error(type);
		if (type == 'NEW') {
			component.set('v.lookupLabel', 'Utilisateur');
			component.set('v.selectedIcon', 'standard:avatar');
			component.set('v.newAbsence.IsUser__c', true);
			component.set("v.isDeleteAbsence", false);
			component.set("v.isEditAbsence", false);
			component.set("v.isNewAbsence", true);
			component.set("v.ClassError", "");
			component.set('v.selectedObjectName', 'User');
		} else if (type == 'EDIT') {
			component.set("v.ClassError", "");
			component.set("v.isDeleteAbsence", false);
			component.set("v.isNewAbsence", false);
			component.set("v.showEditForm", false);
			component.set("v.isEditAbsence", true);
		} else {
			component.set("v.ClassError", "");
			component.set("v.isNewAbsence", false);
			component.set("v.isEditAbsence", false);
			component.set("v.showDeleteForm", false);
			component.set("v.isDeleteAbsence", true);
		}
	},
	onChangeListAbsence: function (component, event, helper) {
		console.log("onChangeListAbsence");
		let allAbsences = component.get("v.allAbsences");
		let absenceId = event.getSource().get("v.value");
		let objToEdit = {};

		for (let i = 0; i < allAbsences.length; i++) {
			if (absenceId == allAbsences[i]["Id"]) {
				objToEdit = allAbsences[i];
				break;
			}
		}
		if (objToEdit['IsUser__c'] == true) {
			component.set("v.editType", 'User');
		} else {
			component.set("v.editType", 'Group');
		}

		let objParsed = {
			'sobjectType': 'Absence__c',
			'Id': objToEdit['Id'],
			'IsUser__c': objToEdit['IsUser__c'],
			'UserIdOrGroupId__c': objToEdit['UserIdOrGroupId__c'],
			'DelegatedUser__c': objToEdit['DelegatedUser__c'],
			'DelegatedGroup__c': objToEdit['DelegatedGroup__c'],
			'StartDate__c': objToEdit['StartDate__c'],
			'EndDate__c': objToEdit['EndDate__c'],
			'Comment__c': objToEdit['Comment__c']
		};
		component.set("v.editRecordAbsence", objParsed);

		let userId = objToEdit['UserIdOrGroupId__c'];
		component.set("v.idUser", userId);//ToReview Later :optimiser ce code ...
		helper.getUserOrGrp(component, event, helper);
		component.set("v.ClassError", "");
		component.set("v.showEditForm", true);
		component.set("v.showPill", true);

	},
	onChangeListAbsencePrevues: function (component, event, helper) {
		console.log("onChangeListAbsencePrevues");
		let allAbsences = component.get("v.allAbsences");
		let absenceId = event.getSource().get("v.value");
		let objToEdit = {};

		for (let i = 0; i < allAbsences.length; i++) {
			if (absenceId == allAbsences[i]["Id"]) {
				objToEdit = allAbsences[i];
				break;
			}
		}
		if (objToEdit['IsUser__c'] == true) {
			component.set("v.editType", 'User');
		} else {
			component.set("v.editType", 'Group');
		}

		let objParsed = {
			'sobjectType': 'Absence__c',
			'Id': objToEdit['Id'],
			'IsUser__c': objToEdit['IsUser__c'],
			'UserIdOrGroupId__c': objToEdit['UserIdOrGroupId__c'],
			'DelegatedUser__c': objToEdit['DelegatedUser__c'],
			'DelegatedGroup__c': objToEdit['DelegatedGroup__c'],
			'StartDate__c': objToEdit['StartDate__c'],
			'EndDate__c': objToEdit['EndDate__c'],
			'Comment__c': objToEdit['Comment__c']
		};
		component.set("v.editRecordAbsence", objParsed);

		let userId = objToEdit['UserIdOrGroupId__c'];
		component.set("v.idUser", userId);
		helper.getUserOrGrp(component, event, helper);
		component.set("v.ClassError", "");
		component.set("v.showDeleteForm", true);
	},
	clearPill: function (component, event, helper) {
		console.log('clearPill');
		component.set('v.showPill', !component.get('v.showPill'));
	},
	onClickSubmitAction: function (component, event, helper) {
		console.log("onClickSubmitAction");
		let userGroupName = component.get("v.selectedLookUpRecord.Name");
		if (userGroupName == '' || userGroupName == null || userGroupName == undefined) {
			component.set("v.ClassError", "slds-has-error");
		} else {
			component.set("v.ClassError", "");
		}
		var validsendForm = component.find('sendFormId').reduce(function (validSoFar, inputCmp) {
			// Displays error messages for invalid fields
			inputCmp.showHelpMessageIfInvalid();
			return validSoFar && inputCmp.get('v.validity').valid;
		}, true);

		// If we pass error checking, do some real work
		if (validsendForm == true && component.get("v.ClassError") == '') {
			let debut = new Date(helper.dateToStringConv(new Date(component.get("v.newAbsence.StartDate__c"))));
			let fin = new Date(helper.dateToStringConv(new Date(component.get("v.newAbsence.EndDate__c"))));
			//var today = new Date();
			var today = new Date(helper.dateToStringConv(new Date()));
			if (validsendForm == true && (debut.getTime() <= fin.getTime())) {
				if (debut.getTime() >= today.getTime() && fin.getTime() >= today.getTime()) {
					component.set("v.newAbsence.UserIdOrGroupId__c", component.get("v.selectedLookUpRecord.Id"));
					if (component.get("v.newAbsence.IsUser__c") == true) {
						component.set("v.newAbsence.DelegatedUser__c", component.get("v.selectedLookUpRecord.Id"));
					}else{
						component.set("v.newAbsence.DelegatedGroup__c", component.get("v.selectedLookUpRecord.Name"));
					}
					component.set("v.msgConfirmModel", $A.get("$Label.c.LTNG016_ConfirmNewLabel"));
					component.set("v.showConfirmModel", true);
					if(debut.getTime() == today.getTime()){
						component.set("v.isWarning", true);
					}
				} else {
					helper.handleErrors('date debut et fin doivent être supérieur à la date d\'aujourd\'hui');
				}
			} else {
				helper.handleErrors('date fin doit être supérieur ou égale à la date debut');
			}
		} else {
			helper.handleErrors('veuillez corriger toutes les erreurs surlignées et réessayer');
		}
	},
	onClickUpdateAction: function (component, event, helper) {
		console.log('onClickUpdateAction');
		let userGroupName = component.get("v.selectedLookUpRecord.Name");
		if (component.get("v.showPill") == true) {
			component.set("v.ClassError", "");
		} else {
			if (userGroupName == '' || userGroupName == null || userGroupName == undefined) {
				component.set("v.ClassError", "slds-has-error");
			} else {
				component.set("v.ClassError", "");
			}
		}
		var validsendForm = component.find('sendFormId').reduce(function (validSoFar, inputCmp) {
			// Displays error messages for invalid fields
			inputCmp.showHelpMessageIfInvalid();
			return validSoFar && inputCmp.get('v.validity').valid;
		}, true);
		// If we pass error checking, do some real work
		if (validsendForm == true && component.get("v.ClassError") == '') {
			let debut = new Date(helper.dateToStringConv(new Date(component.get("v.editRecordAbsence.StartDate__c"))));
			let fin = new Date(helper.dateToStringConv(new Date(component.get("v.editRecordAbsence.EndDate__c"))));
			//var today = new Date();
			var today = new Date(helper.dateToStringConv(new Date()));

			if (validsendForm == true && (debut.getTime() <= fin.getTime())) {

				if (debut.getTime() >= today.getTime() && fin.getTime() >= today.getTime()) {
					if (component.get("v.showPill") == false) {
						component.set("v.editRecordAbsence.UserIdOrGroupId__c", component.get("v.selectedLookUpRecord.Id"));
						if (component.get("v.editRecordAbsence.IsUser__c") == true) {
							component.set("v.editRecordAbsence.DelegatedUser__c", component.get("v.selectedLookUpRecord.Id"));
							component.set("v.editRecordAbsence.DelegatedGroup__c", '' );
						}else{
							component.set("v.editRecordAbsence.DelegatedUser__c", null );
							component.set("v.editRecordAbsence.DelegatedGroup__c", component.get("v.selectedLookUpRecord.Name"));
						}
					}
					console.log("sucess update");
					component.set("v.msgConfirmModel", $A.get("$Label.c.LTNG016_ConfirmEditLabel"));
					component.set("v.showConfirmModel", true);
					if(debut.getTime() == today.getTime()){
						component.set("v.isWarning", true);
					}
				} else {
					helper.handleErrors('date debut et fin doivent être supérieur à la date d\'aujourd\'hui');
				}
			} else {
				helper.handleErrors('date fin doit être supérieur à la date debut');
			}
		} else {
			helper.handleErrors('veuillez corriger toutes les erreurs surlignées et réessayer');
		}

	},
	onClickDeleteAction: function (component, event, helper) {
		console.log('onClickDeleteAction');
		component.set("v.msgConfirmModel", $A.get("$Label.c.LTNG016_ConfirmDeleteLabel"));
		component.set("v.showConfirmModel", true);
	},
	ouiAction: function (component, event, helper) {
		if (component.get("v.isNewAbsence") == true) {
			helper.submitNewAbsence(component, event, helper);
		} else if (component.get("v.isEditAbsence") == true) {
			helper.submitAbsenceEdited(component, event, helper);
		} else if (component.get("v.isDeleteAbsence") == true) {
			helper.submitAbsenceDeleted(component, event, helper);
		}
		component.set("v.isWarning", false);
		component.set("v.showConfirmModel", false);
	},
	nonAction: function (component, event, helper) {
		component.set("v.isWarning", false);
		component.set("v.showConfirmModel", false);
	},
})