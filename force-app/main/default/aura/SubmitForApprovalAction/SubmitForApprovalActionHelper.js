({
	//debut-aniss
	doInit: function (component, event, helper) {
		var service = component.find("service");


		service.validateInitApproval($A.getCallback(function (error, message) {
			debugger;
			console.log('validateInitApproval ' + JSON.stringify(message));
			component.set("v.errorMessage", message);
			if (message != null) {
				component.set("v.showError", true);
			} else {
				component.set("v.showError", false);
			}
			component.set("v.showContent", true);
		}));

	},

	handleErrors: function (errors) {
		console.log('inside Handle errors ' + JSON.stringify(errors));
		// Configure error toast
		let toastParams = {
			mode: 'sticky',
			title: "Erreur",
			message: errors, // Default error message
			type: "error"
		};
		// Pass the error message if any
		if (errors && Array.isArray(errors) && errors.length > 0) {
			toastParams.message = errors[0].message;
			//console.error(errors[0].pageErrors[0].message);
		}
		// Fire error toast
		let toastEvent = $A.get("e.force:showToast");
		toastEvent.setParams(toastParams);
		toastEvent.fire();
	},
	checkSomeObjects: function (component, event, helper) {
		var service = component.find("service");

		if (component.get("v.sObjectName") == 'Reception__c') {
			service.getNumberOfFiles($A.getCallback(function (error, number) {
				if (number == 0) {
					$A.get("e.force:closeQuickAction").fire();
					helper.handleErrors('Il faut avoir un bon de livraison attaché à cette réception avant de soumettre pour approbation !');
					component.set("v.showContent", false);
				}
			}));
		}
		else if (component.get("v.sObjectName") == 'TechnicalPayment__c') {
			service.getNumberOfFiles($A.getCallback(function (error, number) {
				if (number == 0) {
					$A.get("e.force:closeQuickAction").fire();
					helper.handleErrors('Il faut remplir tous les fichiers manquants avant de soumettre pour approbation !');
					component.set("v.showContent", false);
				}
			}));
		} else if (component.get("v.sObjectName") == 'PurchaseOrder__c') {
			service.CheckFilesByRecordId($A.getCallback(function (error, message) {
				if (message != '') {
					$A.get("e.force:closeQuickAction").fire();
					helper.handleErrors(message);
					component.set("v.showContent", false);
				} else {
					service.checkRequiredFields($A.getCallback(function (error, msg) {
						if (msg != '') {
							$A.get("e.force:closeQuickAction").fire();
							helper.handleErrors(msg);
							component.set("v.showContent", false);
						}else{
							service.checkFieldsValues($A.getCallback(function (error, message) {
								if (message != '') {
									$A.get("e.force:closeQuickAction").fire();
									helper.handleErrors(message);
									component.set("v.showContent", false);
								}
							}));		
						}
					}));
					//pour l'instant on a desactivé cette regle : Les lignes doivent être de même type !
					/*
					service.CheckLineAssetOrChargeType($A.getCallback(function (error, isTrue) {
						if (isTrue == false) {
							$A.get("e.force:closeQuickAction").fire();
							helper.handleErrors($A.get("$Label.c.SubmitForApproval"));
							component.set("v.showContent", false);
						}
					}));
					*/
				}
			}));
		} else if (component.get("v.sObjectName") == 'Account') {
			service.checkRequiredFields($A.getCallback(function (error, msg) {
				if (msg != '') {
					$A.get("e.force:closeQuickAction").fire();
					helper.handleErrors(msg);
					component.set("v.showContent", false);
				}
			}));
		} else if (component.get("v.sObjectName") == 'Invoice__c') {
			service.checkRequiredFields($A.getCallback(function (error, msg) {
				if (msg != '') {
					$A.get("e.force:closeQuickAction").fire();
					helper.handleErrors(msg);
					component.set("v.showContent", msg);
				} else {
					service.checkAmountBCRelatedToInvoices($A.getCallback(function (error, isTrue) {
							if (isTrue == false) {
							$A.get("e.force:closeQuickAction").fire();
							helper.handleErrors('Le montant TTC facturé pour le bon de commande lié à cette facture a été dépassé!');
							component.set("v.showContent", false);
						}
					}));
				}
			}));
		}

		if (component.get('v.sObjectName') == 'Contract__c' || component.get('v.sObjectName') == 'Invoice__c' ||
			component.get('v.sObjectName') == 'PurchaseOrder__c' || component.get('v.sObjectName') == 'Reception__c') {
			service.getTotalAmountTTc($A.getCallback(function (error, number) {
				var field = '';
				if (component.get('v.sObjectName') == 'Contract__c')
					field = ' montant total du contrat ';
				else if (component.get('v.sObjectName') == 'Invoice__c')
					field = ' montant Total TTC ';
				else if (component.get('v.sObjectName') == 'PurchaseOrder__c')
					field = ' coût total TTC ';
				else if (component.get('v.sObjectName') == 'Reception__c')
					field = ' Montant Total TTC reçu ';
				if (number != null && number == 0.0) {
					console.log(' numbeer ' + number);
					$A.get("e.force:closeQuickAction").fire();
					helper.handleErrors('Il faut que le  ' + field + '  soit supérieure à 0 pour soumettre l\'objet à l\'approbation !');
					component.set("v.showContent", false);
				}
				else {
					helper.doInit(component, event, helper);
				}
			}));
		} else {
			helper.doInit(component, event, helper);
		}
	}
	//fin
})