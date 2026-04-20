({
    hlpGetApprovalStepsJson : function(component , helper) {
        component.set("v.showspinner", true);
        var action = component.get('c.getApprovalStepsJson');
        action.setParams(
            {
                recordId: component.get("v.recordId")
            });
        
        action.setCallback(this, function(a) {
            debugger;
            var rejected= component.get("v.Rejeter");
            var approved= component.get("v.Approuver");
            var initiale= component.get("v.NotStarted");
            var encours= component.get("v.Encours");
            var response = a.getReturnValue();
            var listuser=[];
            if(response != null){
                 
                component.set("v.jsonWrap", response);
                component.set("v.lengthuser", response.steps.length);
                component.set("v.showspinner", false);
                for(let i=0 ; i <response.steps.length ; i++ ){
                    listuser.push(response.steps[i].ApprovalID);
                    component.set("v.UserIdUrl" ,listuser)
                    if( response.steps[i].stepStatus != approved && response.steps[i].stepStatus != rejected && response.steps[i].stepStatus != initiale && response.steps[i].stepStatus != encours ){
                        component.set("v.tooltip" ,true);
                        var pop = component.get("v.tooltip");
                        console.log("mmmmpoooooooooop"+pop);
                    }
                    else{
                        component.set("v.tooltip" ,false);
                    }
                    
                }
            }else{
                //component.set("v.Message", "Aucun fichier trouvé");
            }
            
            // $A.util.addClass(spinnerMain, "slds-hide");
            helper.getImageUser(component,listuser);
            
            
        });
        $A.enqueueAction(action);  
        
        
    }  , 
    getImageUser : function(component,UserIdUrl ) {
        console.log("beginFunctionS");
        var listurimage=[];
        for(let i=0 ; i <UserIdUrl.length ; i++){
            var action = component.get('c.getPhotoUrl');
            action.setParams(
                {
                    iduser: UserIdUrl[i]
                });
            action.setCallback(this, function(a) {
                var response = a.getReturnValue();
                listurimage.push(response); 
                component.set("v.lengthuser1", listurimage.length);
                component.set("v.UserIdUrlph" ,listurimage)                
            });
            
            $A.enqueueAction(action); 
            
        }
        
        
        // }
        // component.set("v.UserIdUrl" , listId);
    },
    getUsersInfo : function(component,UserIdUrl ) {
        
        var listurimage=[];
        console.log("mmmmmmmmmmmmmm "+UserIdUrl);
        
        for(let i=0 ; i <UserIdUrl.length ; i++){
            var action = component.get('c.getPhotoUrl');
            action.setParams(
                {
                    iduser: UserIdUrl[i]
                });
            action.setCallback(this, function(a) {
                var response = a.getReturnValue();
                listurimage.push(response); 
                component.set("v.listIdUsersImage" ,listurimage)
                console.log("listegroupeee "+response);
                
            });
            
            $A.enqueueAction(action); 
            
        }
    },
    getGroupsId : function(component )
    {
        var action = component.get('c.getgroupsId');
        action.setCallback(this, function(a) {
            var GroupsId =[];
            var response = a.getReturnValue();
            GroupsId.push(response); 
            component.set("v.Listgroups",response );
            console.log("********mmmmllkjjjjj"+response);
            
        });
        
        $A.enqueueAction(action); 
        
        
    }
    
    
})