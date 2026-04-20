import { LightningElement, api, wire, track } from 'lwc';

import { getRecord, getFieldValue  } from 'lightning/uiRecordApi';
import { loadStyle } from 'lightning/platformResourceLoader';

/**Static Ressources */
import DisplayButtonApprobation from '@salesforce/resourceUrl/DisplayButtonApprobation';
import HideButtonApprobation from '@salesforce/resourceUrl/HideButtonApprobation';
import DisplaySubmitApprobation from '@salesforce/resourceUrl/DisplaySubmitApprobation';
import HideSubmitApprobation from '@salesforce/resourceUrl/HideSubmitApprobation';
import DisplayRollbackButton from '@salesforce/resourceUrl/DisplayRollbackButton';
import HideRollbackButton from '@salesforce/resourceUrl/HideRollbackButton';


const statut='En cours de validation';
const status='Rejeté(e)'
export default class LWC003_PatchQuickActions extends LightningElement {

    @api recordId;
    @api objectApiName;
    @track fields = [];
    connectedCallback(){
        this.fields = [
            this.objectApiName + '.TECH_DisplayButtonApprobation__c',
            this.objectApiName + '.TECH_DisplaySubmitApprobation__c',
            this.objectApiName + '.Status__c'
        ];
    }

    @wire(getRecord, { recordId: '$recordId', fields: '$fields' })
    wiredRecord({error, data}) {
        if (error) {
            console.debug('error: ' + error);
        }
        else if (data) {
            
            let displayButtonApprobation = data.fields.TECH_DisplayButtonApprobation__c.value;
            let displaySubmitApprobation = data.fields.TECH_DisplaySubmitApprobation__c.value;
            let displayRollbackButton =data.fields.Status__c.value;
           
            
            
            //Rollback for fournisseur
            if (displayRollbackButton==statut|| displayRollbackButton==status){
                loadStyle(this,DisplayRollbackButton);
            }
            else{
                loadStyle(this,HideRollbackButton);
            }
            //Submit for approval
            if(displayButtonApprobation){
                loadStyle(this,DisplayButtonApprobation);
                //loadStyle(this,DisplaySubmitApprobation);
            }else{
                loadStyle(this,HideButtonApprobation);
                //loadStyle(this,HideSubmitApprobation);
            }

            //Approuver
            if(displaySubmitApprobation){
                loadStyle(this,DisplaySubmitApprobation);
            }else{
                loadStyle(this,HideSubmitApprobation);
            }
        }
    }

}