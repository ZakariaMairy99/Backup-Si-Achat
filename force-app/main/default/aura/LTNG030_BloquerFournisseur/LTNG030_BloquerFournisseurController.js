({
	onClickSubmitAction : function(component, event, helper) {
		console.log('submit');
		let recordId = component.get('v.recordId');
		var action = component.get('c.AccountBloquer');
        action.setParams(
            {
                recordId:recordId 
            });

        action.setCallback(this, function (actionResult) {
            console.log("tesst 1 ");
            var statut = actionResult.getState();
            if (statut === "SUCCESS") {
                console.log("success ");
				//handel success
                helper.handleSuccess("Votre Fournisseur est bloqué !");
            } else if (statut === "ERROR") {
                console.error("handled error ");
                // Process error returned by server
                console.log(actionResult.getError());
                console.log(JSON.stringify(actionResult.getError()) );
                helper.handleErrors(actionResult.getError());
            }
            else {
                // Handle other reponse states
                console.error("AUTRE ERROR");
			}
			$A.get("e.force:closeQuickAction").fire();
            window.location.reload();
        });
        
        $A.enqueueAction(action);
	},
	onClickCancelAction : function(component, event, helper) {
		console.log('cancel');
		$A.get("e.force:closeQuickAction").fire();
	}
})