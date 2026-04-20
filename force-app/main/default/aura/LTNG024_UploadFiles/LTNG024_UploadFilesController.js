({
	doInit : function(component, event, helper) {
		helper.doInit(component, event, helper);
	}
	,
	handleUploadFinished: function(component, event, helper) {
		// After upload finished, reload file list
		helper.loadFiles(component, event, helper);
		// Optional: show a toast via helper (helper.handleErrors uses force:showToast)
	}
})