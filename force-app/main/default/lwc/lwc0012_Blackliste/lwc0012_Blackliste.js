import { LightningElement,track, api, wire } from 'lwc';
import getObjectClone from '@salesforce/apex/BlacklisteController.AccountBlackliste';
import {ShowToastEvent} from 'lightning/platformShowToastEvent';

 
export default class Lwc0012_Blackliste extends LightningElement {


    @api recordId ;



handleClick(){
    console.log('handleClick');
   // console.log('objectParent'+this.objectParent);
    console.log('this.recordId '+this.recordId);

    getObjectClone({ recordId:this.recordId})
            .then(result => {
                console.log('inside ');
                this.field = result;
                console.log(this.field);
                console.log(typeof this.field); 
                var value = true; 
                 const valueChangeEvent = new CustomEvent("closeQuickActionModal", {
                    detail: { value }
             });

            
             console.log(this.field);
            if(this.field==false){  const evt = new ShowToastEvent({
                title: 'Erreur',
                message: 'Objet doit être en cours de validation ou bien approuvé',
                variant: 'error',
                mode: 'dismissable'
            });
            this.dispatchEvent(evt);

}
        if(this.field==true){ const evt = new ShowToastEvent({
            title: 'SUCCESS',
            message: 'Vous avez blacklistez le fournisseurs. ',
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(evt);
   document.location.reload(true);
}
             
            
                
            })
            .catch(error => {
                this.error = error.body.pageErrors[0].message;
                console.log('testtt'+ this.error);
                const evt = new ShowToastEvent({
                    title: 'Erreur ',
                    message: this.error , 
                    variant: 'error',
                    mode: 'dismissable'
                });
                this.dispatchEvent(evt);
                this.closeAuraModal();
            });


      
        
}

closeAuraModal(){
    console.log('closeAuraModal');
    var value = true; 
             const valueChangeEvent = new CustomEvent("closeQuickActionModal", {
                    detail: { value }
             });
             console.log('dispatchEvent');

    this.dispatchEvent(valueChangeEvent); 
}

}