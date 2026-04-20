({
	doInit: function (component, event, helper) {
		helper.doInit(component, event, helper);
	},

	clickPreview: function (component, event, helper) {
        component.set("v.childAttribute","NOT_REFRESH");
		//console.log('---preview record---');
		let id = event.getSource().get("v.value");
		component.set("v.selectedId", id);
		//console.log('recordId Preview****' + id);
		component.set("v.afficherPopUp", true);
		//helper.recUpdatedEvent(component, event, helper);


	},

	closeModal: function (component, event, helper) {
		component.set("v.afficherPopUp", false);
	},

	clickClone: function (component, event, helper) {
        component.set("v.childAttribute","NOT_REFRESH");
		let sObjectName = component.get("v.sObjectName");
		let recordToCloneId = event.getSource().get("v.value");

		var action = component.get('c.cloneRecord');
		action.setParams({
			"sObjectName": sObjectName,
			"recordId": recordToCloneId
		});
		action.setCallback(this, function (actionResult) {
			var statut = actionResult.getState();
			if (statut === "SUCCESS") {
				helper.handleSuccess("Enregistrement est cloné avec succès!");
				helper.getTableRows(component, event, helper);
				component.set("v.selectedId", recordToCloneId);
                component.set("v.childAttribute","refreshHeader");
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

	clickEdit: function (component, event, helper) {
        component.set("v.childAttribute","NOT_REFRESH");
		let id = event.getSource().get("v.value");
		component.set("v.selectedId", id);
		let editRecordEvent = $A.get("e.force:editRecord");
		editRecordEvent.setParams({
			"recordId": id
		});
		editRecordEvent.fire();
	},

	clickDelete: function (component, event, helper) {
        component.set("v.childAttribute","NOT_REFRESH");
		let id = event.getSource().get("v.value");
		component.set("v.selectedId", id);
		component.set("v.showConfirmModel", true);
	},

	// Workarround to refresh the datatable
	handleLoadPL: function (component, event, helper) {
        //console.error('handleLoad child cmp');
		let sObjectName = component.get("v.sObjectName");
		let selectedId = component.get("v.selectedId");
		let lastModifiedDateId = component.find("lastModifiedDateId").get("v.value");
		/* console.log(sObjectName);
		console.log(selectedId);
		console.log(lastModifiedDateId); */
		if (selectedId != null && lastModifiedDateId != null ) {
			//console.error('handleLoad child cmp after if');
			//aniss-debut to change the header in parent cmp
			$A.get('e.force:refreshView').fire();
			component.set("v.childAttribute","refreshHeader");
			//fin
			helper.getTableRows(component, event, helper);
		}
	},

	onRowSelection: function (component, event, helper) {
		let selectedLines = component.get('v.selectedLines');

		let ligneId = event.getSource().get('v.name');
		let checked = event.getSource().get('v.value');

		if (checked) {
			selectedLines.push(ligneId);
		} else if (!checked) {
			selectedLines.pop(ligneId);
		}
		component.set('v.selectedLines', selectedLines);
		//console.error('Lignes selected');
		//console.error(selectedLines);
	},

	ouiAction: function (component, event, helper) {
		let sObjectName = component.get("v.sObjectName");
		let id = component.get("v.selectedId");

		var action = component.get('c.deleteRecord');
		action.setParams({
			"sObjectName": sObjectName,
			"recordId": id,
		});
		action.setCallback(this, function (actionResult) {
			var statut = actionResult.getState();
			if (statut === "SUCCESS") {
				helper.handleSuccess("Enregistrement est supprimé avec succès!");
				helper.getTableRows(component, event, helper);
				component.set("v.childAttribute","refreshHeader");
			} else if (statut === "ERROR") {
				// Process error returned by server
				helper.handleErrors(actionResult.getError());
			}
			else {
				console.error("AUTRE ERROR");
				// Handle other reponse states
			}
			component.set("v.showConfirmModel", false);
		});
		$A.enqueueAction(action);
	},

	nonAction: function (component, event, helper) {
		component.set("v.showConfirmModel", false);
	}
})