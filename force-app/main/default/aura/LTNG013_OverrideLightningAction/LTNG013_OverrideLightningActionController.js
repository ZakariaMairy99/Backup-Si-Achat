({
	doInit: function (component, event, helper) {

		/* let errors = 'Vous ne pouvez pas creer un enregistrement de cet objet manuellement!';
		let toastParams = {
			title: "Erreur",
			message: errors,
			type: "error"
		};
		if (errors && Array.isArray(errors) && errors.length > 0) {
			toastParams.message = errors[0].message;
		}
		let toastEvent = $A.get("e.force:showToast");
		toastEvent.setParams(toastParams);
		toastEvent.fire(); */

		/* let currentUrl = window.location.href;
		let lastIndex = currentUrl.lastIndexOf("/new");
		var urlRedirected = currentUrl.substring(0, lastIndex);
		urlRedirected +='/list?filterName=Recent' */

		//history.back();
		//window.location.replace(urlRedirected);
		//setTimeout(() => { history.back(); }, 2);
	},
	cancelDialog: function (component, event, helper) {
		//history.back();
		var listViewRedirectEvent = $A.get('e.force:navigateToList');
		listViewRedirectEvent.setParams({
			"scope": component.get("v.sObjectName")
		});
		listViewRedirectEvent.fire();
	}
})