({
	onClickSubmitAction : function(component, event, helper) {
		console.log('submit');
		let recordId = component.get('v.recordId');
		var action = component.get('c.recordReactivate');
        action.setParams(
            {
                recordId:recordId 
            });

        action.setCallback(this, function (actionResult) {
            var statut = actionResult.getState();
            if (statut === "SUCCESS") {
				//handel success
                helper.handleSuccess("Votre Enregistrement est activé !");
                window.location.reload();
            } else if (statut === "ERROR") {
                // Process error returned by server
                helper.handleErrors(actionResult.getError());
            }
            else {
                // Handle other reponse states
                console.error("AUTRE ERROR");
			}
			$A.get("e.force:closeQuickAction").fire();
            
        });
        
        $A.enqueueAction(action);
	},
	onClickCancelAction : function(component, event, helper) {
		console.log('cancel');
		$A.get("e.force:closeQuickAction").fire();
	}
})