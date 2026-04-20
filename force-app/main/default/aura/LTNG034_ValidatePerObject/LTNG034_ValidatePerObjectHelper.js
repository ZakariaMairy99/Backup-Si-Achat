({
	showToast: function (type, title, message) {
		var toastEvent = $A.get("e.force:showToast");
		toastEvent.setParams({
			"type": type,
			"title": title,
			"message": message
		});
		toastEvent.fire();
	},
	getUser: function (component, event, helper) {
		var action = component.get('c.getLoggedInUser');
		action.setCallback(this, function (response) {
			if (response.getState() === 'SUCCESS') {
				let user = response.getReturnValue();
				console.log(user);
				component.set('v.user', user);
				helper.getElementsToValidate(component, event, helper);

			} else if (response.getState() === "ERROR") {
				helper.handleErrors(response.getError());
				helper.hideSpinner(component);
			} else {
				helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
				helper.hideSpinner(component);
			}
		});
		$A.enqueueAction(action);
	},
	getElementsToValidate: function (component, event, helper) {
		var action = component.get('c.getElementsToValidate');
		let self = this;
		action.setCallback(self, function (response) {
			if (response.getState() === 'SUCCESS') {
				let objs = [];
				let result = response.getReturnValue();
				let mapObjs = Object.entries(result);

				if (mapObjs.length > 0) {

					mapObjs.forEach(tab => {
						objs.push({
							recordId: tab[0],
							objRecord: tab[1],
							lastAction: ''
						});
					});
					component.set('v.totalObjs', objs.length);
					component.set('v.currentObjStep', 1);
					component.set('v.currentObj', objs[0].invoice);
					component.set('v.currentPdf', objs[0].fileId);
					component.set('v.currentObjLastAction', objs[0].lastAction);
					component.set('v.objList', objs);
					console.log(JSON.stringify(objs));
				} else {
					//self.showToast('warning', 'Erreur', 'Pas d\'enregistrement');
					console.log('no object to validate');
				}
			} else {
				helper.handleErrors($A.get("$Label.c.LTNG_InternalErrorContactAdmin"));
			}
			component.set('v.componentReady', true);
			helper.hideSpinner(component);
		});
		$A.enqueueAction(action);
	},
	showSpinner: function (component) {
		component.set('v.spinner', '');
	},
	hideSpinner: function (component) {
		component.set('v.spinner', 'slds-hide');
	},
	handleErrors: function (errors) {
		// Configure error toast
		let toastParams = {
			mode: "sticky",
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
	}
})