({
	doInit: function (component, event, helper) {
		helper.getIsoCode(component, event, helper);
		helper.getTableFieldSet(component, event, helper);
	},

	getLockValue: function (component) {
		var action = component.get('c.getLockValue');
		action.setParams({
			sObjectName: component.get("v.parentFieldName"),
			recordId: component.get("v.recordId")
		});
		action.setCallback(this, function (response) {
			var lockValue = response.getReturnValue();
			component.set("v.isLocked2", lockValue);
            //console.error('///////////// isLocked2');
			//console.log('locked field: ' + component.get("v.isLocked2"));
		})
		$A.enqueueAction(action);
	},


	getTableFieldSet: function (component, event, helper) {
		var action = component.get("c.getFieldSet");
		action.setParams({
			sObjectName: component.get("v.parentFieldName"),
			fieldSetName: component.get("v.parentFieldSetName")
		});

		action.setCallback(this, function (response) {
			var fieldSetObj = JSON.parse(response.getReturnValue());
			component.set("v.headerFieldSet", fieldSetObj);
			//console.error('///////////// headerFieldSet');
			//debut
			/* var fieldlist = fieldSetObj ; 
			for(var ff in fieldlist ){
				console.log('-Fields type' , fieldlist[ff] ) ;
				if(fieldlist[ff].type == "CURRENCY"){
					component.set("v.isCurrencyField", true);
				}
			} */
			//fin

			//Call helper method to fetch the records
			helper.getFieldSetValues(component, event, helper);
		})
		$A.enqueueAction(action);
	},

	getIsoCode: function (component, event, helper) {
		var action = component.get("c.getIsoCode");
		action.setParams({
			sObjectName: component.get("v.parentFieldName"),
			recordId: component.get("v.recordId")
		});
		action.setCallback(this, function (response) {
			var isoCode = response.getReturnValue();
			component.set("v.isoCode ", isoCode['CurrencyIsoCode']);
			component.set("v.isoCodeLabel ", isoCode['CurrencyLabel']);
            //console.error('///////////// isoCode');
			//console.log('isoCode field: ' + component.get("v.isoCode"));
		})
		$A.enqueueAction(action);
	},

	getFieldSetValues: function (component, event, helper) {
		var action = component.get("c.getRecords");
		var fieldSetValues = component.get("v.headerFieldSet");
		var setfieldNames = new Set();
		for (var c = 0, clang = fieldSetValues.length; c < clang; c++) {
			if (!setfieldNames.has(fieldSetValues[c].name)) {
				setfieldNames.add(fieldSetValues[c].name);
			}
		}
		var arrfieldNames = [];
		setfieldNames.forEach(v => arrfieldNames.push(v));
		action.setParams({
			sObjectName: component.get("v.parentFieldName"),
			parentFieldName: "Id",
			parentRecordId: component.get("v.recordId"),
			fieldNameJson: JSON.stringify(arrfieldNames)
		});
		action.setCallback(this, function (response) {
			let list = JSON.parse(response.getReturnValue());
			//console.error('---------------fieldSetObj fieldSetValues---------------');
			//console.log(fieldSetValues);
			//console.error('-------------------- valuesFieldSet Results -------------------------->');
			//console.log(list);
			let valuesFieldSet = [];
			for (let c = 0, clang = fieldSetValues.length; c < clang; c++) {
				let obj = {};
				obj['label'] = fieldSetValues[c].label;
				obj['type'] = fieldSetValues[c].type;
				if (list && Array.isArray(list) && list.length > 0) {
					obj['value'] = list[0][fieldSetValues[c].name];
				} else {
					obj['value'] = 'null';
				}
				valuesFieldSet.push(obj);
			}
			//console.error('--------------------Final result-------------------------');
			//console.log(valuesFieldSet);
			component.set("v.valuesFieldSet", valuesFieldSet);
		})
		$A.enqueueAction(action);
	},
	//aniss
	getRecordTypeId: function (component) {
		let lineRecordTypeName = component.get("v.lineRecordTypeName");
		let AddProductWithOutCatalog = component.get("v.AddProductWithOutCatalog");
		if (AddProductWithOutCatalog == true && lineRecordTypeName != null  && typeof lineRecordTypeName != 'undefined' && lineRecordTypeName.trim() != '') {
			var action = component.get('c.getRecordTypeIdByName');
			action.setParams({
				recordTypeName: lineRecordTypeName.trim(),
				sObjectName: component.get("v.sObjectName")
			});
			action.setCallback(this, function (response) {
                //console.error('///////////// recordTypeId');
				let recordTypeId = response.getReturnValue();
				if (recordTypeId != '') {
					component.set("v.lineRecordTypeId", recordTypeId);
				}
			})
			$A.enqueueAction(action);
		}
	}
})