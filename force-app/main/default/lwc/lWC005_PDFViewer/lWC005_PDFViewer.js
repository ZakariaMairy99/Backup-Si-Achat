import { LightningElement, api } from 'lwc';

export default class LWC005_PDFViewer extends LightningElement {
    @api fileId;
    @api heightInRem;
 
    get pdfHeight() {
        return 'height: ' + this.heightInRem + 'rem !important;';
    }
    
    get url() {
        return '/sfc/servlet.shepherd/document/download/' + this.fileId;
    }
}