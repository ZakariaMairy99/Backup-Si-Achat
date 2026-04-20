import { LightningElement, wire, track } from 'lwc';
import getPurchaseStats from '@salesforce/apex/PurchasingDashboardController.getPurchaseStats';
import getRecentRequests from '@salesforce/apex/PurchasingDashboardController.getRecentRequests';

// On garde uniquement les couleurs utiles pour la DF
const COLORS = {
    'Validée':   '#002651', // Vert
    'Rejetée':   '#fb0707ff', // Rouge
    'Livrée':    '#2fd523ff', // Bleu
    'Default':   '#BDBDBD',  // Gris de sécurité
    'Brouillon': '#008DFF'
};

const COLUMNS = [
    { label: 'Référence', fieldName: 'Name', type: 'text', initialWidth: 120 },
    // UPDATE: We changed fieldName from 'Description__c' to 'DescriptionPlain'
    { label: 'Description', fieldName: 'DescriptionPlain', type: 'text' },
    { label: 'Demandeur', fieldName: 'OwnerName', type: 'text', initialWidth: 150 },
    { label: 'Statut', fieldName: 'Status__c', type: 'text', initialWidth: 120, 
      cellAttributes: { 
          class: 'slds-text-title_bold',
          style: { fieldName: 'statusStyle' } 
      } 
    }
];

export default class PurchasingDashboard extends LightningElement {
    @track chartData = [];
    @track tableData = [];
    @track totalRequests = 0;
    donutStyle = '';
    columns = COLUMNS;
    hasData = false;

    @wire(getPurchaseStats)
    wiredStats({ error, data }) {
        if (data) {
            let total = data.reduce((a, b) => a + b.count, 0);
            this.totalRequests = total;
            let currentAngle = 0;
            let gradientParts = [];

            this.chartData = data.map(item => {
                let color = COLORS[item.status] || COLORS['Default'];
                let percentage = (item.count / total) * 100;
                let endAngle = currentAngle + (percentage * 3.6);

                gradientParts.push(`${color} ${currentAngle}deg ${endAngle}deg`);
                currentAngle = endAngle;

                return {
                    ...item,
                    percentage: percentage.toFixed(1),
                    colorStyle: `background-color: ${color}`
                };
            });

            this.donutStyle = `background: conic-gradient(${gradientParts.join(', ')});`;
            this.hasData = total > 0;
        } else if (error) {
            console.error(error);
        }
    }

    @wire(getRecentRequests)
    wiredTable({ error, data }) {
        if (data) {
            this.tableData = data.map(row => {
                let color = COLORS[row.Status__c] || COLORS['Default'];
                return {
                    ...row,
                    OwnerName: row.Owner ? row.Owner.Name : '',
                    // UPDATE: Clean the HTML here
                    DescriptionPlain: this.stripHtml(row.Description__c),
                    statusStyle: `color: ${color};`
                };
            });
        } else if (error) {
            console.error(error);
        }
    }

    // UPDATE: Helper function to remove HTML tags and decode entities
    stripHtml(html) {
        if (!html) return '';
        // Using DOMParser handles tags AND special chars like &#39; automatically
        let doc = new DOMParser().parseFromString(html, 'text/html');
        return doc.body.textContent || "";
    }
}