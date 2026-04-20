({
    doInit: function(component, event, helper) {
       
        helper.hlpGetApprovalStepsJson(component,helper);
       // helper.getGroupsId(component);

    },
    Usermodal: function(component, event, helper){
        component.set("v.modalUsers", true);
       // var idusr = event.getSource().get("v.id");
       // console.log("iduserttttttttttt"+idusr);
        var idUser = event.target.id;
        component.set("v.IdUser", idUser);
        
    },
    openModel: function(component, event, helper) {
        // for Display Model,set the "isOpen" attribute to "true"
        var listIdusers= [];
        component.set("v.isOpen", true);
        var searchResults = event.target.id;
        var action = component.get('c.getUserGroupInfo');
        action.setParams(
       {
        idgroupe: searchResults
       });
   
       action.setCallback(this, function(a) {
       var response = a.getReturnValue();
       
       for(let i=0 ; i <response.length ; i++ ){
        listIdusers.push(response[i].UserOrGroupId); 
        component.set("v.listIdusers", listIdusers);
        console.log("iiiiiiiii"+listIdusers);

    }
       console.log("usersss"+listIdusers)
       helper.getUsersInfo(component,listIdusers);

   });
  
   $A.enqueueAction(action); 
    
        console.log("Id GROUP"+searchResults);
     },
   
     closeModel: function(component, event, helper) {
        // for Hide/Close Model,set the "isOpen" attribute to "Fasle"  
        component.set("v.isOpen", false);
        component.set("v.modalUsers", false);
        
     }
    
})