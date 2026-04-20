({
    closeQuickActionModal : function(component, event, helper) {
       console.log('closeQuickActionModal');
       $A.get("e.force:closeQuickAction").fire();
   } 

})