import { LightningElement, api } from 'lwc';

export default class OffersTable extends LightningElement {
    _offers = [];

    @api 
    get offers() {
        return this._offers;
    }
    set offers(value) {
        this._offers = value.map(offer => ({
            ...offer,
            statusClass: this.getStatusClass(offer.status)
        }));
    }

    getStatusClass(status) {
        const baseClass = 'slds-badge slds-text-body_small';
        switch (status) {
            case 'Acceptée': return `${baseClass} slds-theme_success`;
            case 'Rejetée': return `${baseClass} slds-theme_error`;
            case 'En cours d\'examen': return `${baseClass} slds-theme_warning`;
            case 'Soumise': return `${baseClass}`;
            default: return baseClass;
        }
    }
}