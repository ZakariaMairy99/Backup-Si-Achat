import { LightningElement,api,track} from 'lwc';
import cloneContract from'@salesforce/apex/AddContractNewVController.cloneContract';
import getUsersModifContract from'@salesforce/apex/AddContractNewVController.getAllowedUsersByContractIds';
import getContractStatus from '@salesforce/apex/AddContractNewVController.getMaptStatusById';
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import Id from '@salesforce/user/Id';

const SUCCESS_MESSAGE = 'Une nouvelle version du contrat a été créé';
const ERROR_UNAUTHORIZED_USER = 'La nouvelle version du contrat n\'est pas créé vous n êtes pas autorisé à modifier le contrat';
const ERROR_STATUS_CLOSED = 'Une nouvelle version du contrat ne peut être créé à partir d\'un contrat de statut fermé';
const ERROR_GENERIC_MESSAGE = 'La nouvelle version du contrat n\'est pas créé';
const TOAST_VARIANT_SUCCESS = 'success';
const TOAST_VARIANT_ALERT = 'alert';
const TOAST_VARIANT_ERROR = 'error';
const CONTRACT_STATUS_CLOSED = 'Fermé'
export default class Lwc003_AddContractNewVersion  extends NavigationMixin(LightningElement) {

    @api recordId;
    @track userId = Id;
    @track fermerContract = false;
    newVersionCreated = false;

    // standard js lwc method Runs when first component renders (onLoad equivalent)
    handleClick(){
        let data = {recordId : this.recordId};
        getContractStatus(data).then(status =>{
            if (status != CONTRACT_STATUS_CLOSED){
                getUsersModifContract(data).then(result=>{
                    if(result != null && result.includes(this.userId)){
                        if(!this.newVersionCreated)
                        this.cloneContractCaller();
                    }else{
                        this.showToastHandler('Erreur',ERROR_UNAUTHORIZED_USER,TOAST_VARIANT_ALERT);
                        this.closeAuraModal();
                    }
                })
            }else{
                this.showToastHandler('Erreur',ERROR_STATUS_CLOSED,TOAST_VARIANT_ALERT);
                this.closeAuraModal();
            }
        })
    
    }
    // Method to clone contract
    cloneContractCaller(){
        console.log('cloneContractCaller '+this.fermerContract);
        this.newVersionCreated = true;
        let data = {recordId:this.recordId , closeContract : this.fermerContract } ; 
        // cloning contract
        cloneContract(data).then(clonedContractId=>{
            if(clonedContractId != null){
                this.showToastHandler('Succés',SUCCESS_MESSAGE,TOAST_VARIANT_SUCCESS);
                this.closeAuraModal();
                //Redirect to the new cloned contract
                this[NavigationMixin.GenerateUrl]( 
                    {
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: clonedContractId,
                            objectApiName: 'Contract__c',
                            actionName: 'view'
                        }}
                ).then(url => window.open(url,"_self"));  
            }else{
                this.showToastHandler('Erreur',ERROR_GENERIC_MESSAGE,TOAST_VARIANT_ALERT);
                this.closeAuraModal();
            }
        })
        .catch((error) => {
            if (error) {
              console.log("Create new version  "+JSON.stringify(error));
              let erreur ;
                  erreur = error.body.pageErrors[0].message;
        
              this.showToastHandler('Erreur',  erreur ,TOAST_VARIANT_ERROR);

            }
          }); 
    }
    //Toast Handler
    showToastHandler(title,message,variant){
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            }),
        );
    }
    // Closes aura modal blank
    closeAuraModal(){
        var value = true; 
                 const valueChangeEvent = new CustomEvent("closeQuickActionModal", {
                        detail: { value }
                 });
        this.dispatchEvent(valueChangeEvent); 
    }

    toggleChanged(event){
        this.fermerContract = event.target.checked;
        console.log('this.fermerContract ' +this.fermerContract);

    }
    
}