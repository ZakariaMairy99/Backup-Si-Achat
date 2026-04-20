({
    handleErrors: function (errors) {
        let toastParams = {
            mode: "dismissible", // 'sticky' can be annoying for simple errors
            title: "Erreur",
            message: "Une erreur inconnue est survenue.",
            type: "error"
        };

        if (errors && Array.isArray(errors) && errors.length > 0) {
            if (errors[0].message) {
                toastParams.message = errors[0].message;
            } else if (errors[0].pageErrors && errors[0].pageErrors.length > 0) {
                toastParams.message = errors[0].pageErrors[0].message;
            }
        }

        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams(toastParams);
        toastEvent.fire();
    },

    handleSuccess: function (message) {
        let toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Succès",
            "type": 'success',
            "message": message
        });
        toastEvent.fire();
    }
})