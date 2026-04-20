({
    doInit: function (component, event, helper) {
        console.log(' submit for approval ');
        //debut -sara
        var service1 = component.find("service");
        service1.validateocjectApproval($A.getCallback(function (error, isTrue) {
            if (isTrue == false) {
                $A.get("e.force:closeQuickAction").fire();
                helper.handleErrors($A.get("$Label.c.SubmitForApprovalAction"));
                component.set("v.showContent", false);
            } else {
                helper.checkSomeObjects(component, event, helper);
            }
        }));
        //fin
    },
    submit: function (component, event, helper) {
        component.set("v.disabled", true);
        var service = component.find("service");
        console.log('Im here lets pass in');
        service.submit($A.getCallback(function (error, message) {
            if(error != null){
                //aniss
                helper.handleErrors(error);
            }else{
                window.location.reload();
                //$A.get('e.force:refreshView').fire();
               // $A.get("e.force:closeQuickAction").fire();

            }
        }));
    },
    cancel: function (component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();
    },
    
})