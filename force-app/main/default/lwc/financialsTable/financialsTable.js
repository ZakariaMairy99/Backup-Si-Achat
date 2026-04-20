import { LightningElement, api } from 'lwc';

export default class FinancialsTable extends LightningElement {
    @api type; // 'po' or 'bill'
    _data = [];

    @api 
    get data() {
        return this._data;
    }
    set data(value) {
        this._data = value;
    }
    
    get processedData() {
        return this.data.map(item => ({
            ...item,
            statusClass: this.getStatusClass(item.status)
        }));
    }

    get isPO() {
        return this.type === 'po';
    }

    get headers() {
        return this.isPO 
            ? ['N° Bon de Commande', 'Date', 'Description', 'Montant', 'Statut']
            : ['N° Facture', 'N° Bon de Commande', 'Date d\'échéance', 'Montant', 'Statut'];
    }

    getStatusClass(status) {
        const baseClass = 'slds-badge slds-text-body_small';
        const poStyles = {
            'Émis': `${baseClass}`,
            'En cours': `${baseClass} slds-theme_warning`,
            'Terminé': `${baseClass} slds-theme_success`
        };
        const billStyles = {
            'En attente': `${baseClass} slds-badge_lightest`,
            'Payée': `${baseClass} slds-theme_success`,
            'En retard': `${baseClass} slds-theme_error`,
        };

        return this.isPO ? poStyles[status] : billStyles[status];
    }
}