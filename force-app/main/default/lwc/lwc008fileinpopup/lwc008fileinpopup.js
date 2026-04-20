import { LightningElement, track,api} from 'lwc';

export default class Lwc008fileinpopup extends LightningElement {


    @api idcntdocument;
    @api lienfichier;
    @track openmodel = false;
 
    openmodal() {
        this.openmodel = true
    }
    closeModal() {
        this.openmodel = false
    } 
    saveMethod() {
       
        this.closeModal();
    }
}