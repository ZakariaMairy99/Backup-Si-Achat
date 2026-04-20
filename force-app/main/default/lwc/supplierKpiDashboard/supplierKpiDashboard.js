import { LightningElement, api, wire, track } from 'lwc';
import getSupplierKpis from '@salesforce/apex/BelP2P_KpiController.getSupplierKpis';

export default class SupplierKpiDashboard extends LightningElement {
    @api recordId;
    
    @track kpis = {
        nbrDa: 0,
        nbrFactures: 0,
        nbrBc: 0,
        chiffreAffairesFormatted: '0,00 MAD'
    };

    @wire(getSupplierKpis, { recordId: '$recordId' })
    wiredKpis({ error, data }) {
        if (data) {
            this.kpis.nbrDa = data.nbrDa || 0;
            this.kpis.nbrFactures = data.nbrFactures || 0;
            this.kpis.nbrBc = data.nbrBc || 0;
            
            // Format Currency
            const ca = data.chiffreAffaires || 0;
            this.kpis.chiffreAffairesFormatted = new Intl.NumberFormat('fr-FR', {
                style: 'currency',
                currency: 'MAD'
            }).format(ca);

        } else if (error) {
            console.error('Error fetching KPIs: ', error);
        }
    }
}