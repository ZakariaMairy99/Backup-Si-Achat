({
	// Workarround to refresh the datatable
	handleLoad: function (component, event, helper) {
		//console.error('handleLoad parent cmp');
        let dontRefresh = component.get("v.parentAttribute");
		if(dontRefresh != null && dontRefresh =='NOT_REFRESH'){
			component.set("v.parentAttribute",null);
            //console.log("EXIT!!");
			return ;
		}
        
		//aniss-debut
		if (component.get("v.parentFieldName") == 'PurchaseOrder__c') {
			component.set("v.EntityId", component.find("entityId").get("v.value"));
		}
		//fin
		component.set("v.approbationStatus", component.find("status").get("v.value"));

		//refresh
		component.set("v.refreshCmp", false);
		component.set("v.refreshCmp", true);

		//aniss
		//To reload the header('Informations générales' Card) after new action (AddProductWithOutCatalog)
		helper.getTableFieldSet(component, event, helper);
	},

	doInit: function (component, event, helper) {
        //console.error("doInit parent");
        let id = component.get("v.recordId");
        //console.error(id);
        component.set("v.recordIdd",id);
		helper.doInit(component, event, helper);
		helper.getLockValue(component);
		helper.getRecordTypeId(component);
	},

	newSalesline: function (component, event, helper) {
		component.set("v.parentAttribute",null);
		let createRecordEvent = $A.get("e.force:createRecord");
		let objectApi = component.get("v.sObjectName");
		let recordId = component.get("v.recordId");
		let parentFieldName = component.get("v.parentFieldName");
		let recordTypeId = component.get("v.lineRecordTypeId");
		let obj = {};
		let key = parentFieldName;

		obj[key] = recordId;
		if (parentFieldName == 'PurchaseOrder__c' || parentFieldName == 'Contract__c' || parentFieldName == 'Invoice__c') {
			obj['Entity__c'] = component.find("entityId").get("v.value");
		}

		if (typeof recordTypeId == 'undefined' || recordTypeId == null || recordTypeId == '') { recordTypeId = null; }

		createRecordEvent.setParams({
			"entityApiName": objectApi,
			"recordTypeId": recordTypeId,
			"defaultFieldValues": obj,
			"navigationLocation": 'LOOKUP', // Workarround to disable the url redirection
			"panelOnDestroyCallback": function (event) {
				$A.get('e.force:refreshView').fire();
			}
		});
		createRecordEvent.fire();
	},


	changeToRefresh : function(component, event, helper) {
        //console.error("changeToRefresh");
        let curentValue = event.getParam("value");
        //console.error(curentValue);
        if( curentValue != null && curentValue == 'refreshHeader'){
			//refresh
			helper.getTableFieldSet(component, event, helper);
			/* component.set("v.refreshHeader", false);
			component.set("v.refreshHeader", true); */
            component.set("v.parentAttribute",null);
        }
    }
})