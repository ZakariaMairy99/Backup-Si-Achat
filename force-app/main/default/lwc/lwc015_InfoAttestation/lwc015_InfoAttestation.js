import { LightningElement,api,track,wire} from 'lwc';
import getLatestAttestationByFournisseurId from '@salesforce/apex/DM042_AttestationRegularite.getLatestAttestationByFournisseurId';

export default class Lwc015_InfoAttestation extends LightningElement {
    @api recordId;
    @track showSpinner = true;
    @track showInfoAttestation = false;
    @track showNoAttestationFound = false;
    @track showAttestationWarning = true;
    @track showScanRequired = false;
    @track attestationActif = {
        'Id': '',
        'DateDebut__c': '',
        'dateFinFormula__c': '',
        'EstEnRegularite__c': '',
        'isActif': ''
    };


    connectedCallback() {
        this.prepareData();
    }
    prepareData(){
        getLatestAttestationByFournisseurId({fournisseurId: this.recordId})
        .then(result => {
            if(result){
                if (!result.DateDebut__c || !result.dateFinFormula__c) {
                    // Scenario 1: ARF created but needs scan
                    this.showScanRequired = true;
                    this.showInfoAttestation = false;
                    this.showNoAttestationFound = false;
                } else {
                    // Check dates
                    let today = new Date();
                    today.setHours(0,0,0,0);
                    let startDate = new Date(result.DateDebut__c);
                    let endDate = new Date(result.dateFinFormula__c);
                    
                    if (today >= startDate && today <= endDate) {
                        // Scenario: Valid
                        result.isActif = result.EstEnRegularite__c ? 'Oui' : 'Non';
                        this.checkIfAttesttaionDateFinIsInTwoMonths(result.dateFinFormula__c) ? this.showAttestationWarning = true : this.showAttestationWarning = false;
                        this.attestationActif = result;
                        this.showInfoAttestation = true;
                        this.showScanRequired = false;
                        this.showNoAttestationFound = false;
                    } else {
                        // Scenario 2: Expired
                        this.showInfoAttestation = false;
                        this.showScanRequired = false;
                        this.showNoAttestationFound = true;
                    }
                }
            } else {
                this.showInfoAttestation = false;
                this.showScanRequired = false;
                this.showNoAttestationFound = true;
            }
            this.showSpinner = false;
        })
        .catch(error => {
            console.log('error',error);
            this.showSpinner = false;
        });
    }

    checkIfAttesttaionDateFinIsInTwoMonths(dateFin){
        // date fin - current date should be greater than 2 months
        let dateFinDate = new Date(dateFin);
        let currentDate = new Date();
        let diffTime = dateFinDate - currentDate;
        let diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
        if(diffDays <= 60){
            return true;
        }
        return false;
    }


    clickme(){
        // get button by class:
        let btn = this.template.querySelector('.btn');
        
        // add class to button:
        btn.classList.add('clicked');
    }
}