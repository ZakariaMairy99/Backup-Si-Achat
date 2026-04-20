import { LightningElement, api } from 'lwc';

export default class DocumentsTable extends LightningElement {
    _documents = [];

    @api
    get documents() {
        return this._documents;
    }
    set documents(value) {
        this._documents = value;
    }
    
    get processedDocuments() {
        return this.documents.map(doc => ({
            ...doc,
            categoryClass: this.getCategoryClass(doc.category)
        }));
    }

    getCategoryClass(category) {
        const baseClass = 'slds-badge slds-text-body_small';
        switch (category) {
            case 'Conformité': return `${baseClass} slds-theme_error`;
            case 'Contrat': return `${baseClass} slds-theme_info`;
            case 'Certificat': return `${baseClass} slds-theme_success`;
            case 'Autre': return `${baseClass} slds-theme_light`;
            default: return baseClass;
        }
    }
}