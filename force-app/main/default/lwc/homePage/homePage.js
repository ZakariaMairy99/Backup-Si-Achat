import { LightningElement } from 'lwc';
import { offers, purchaseOrders, bills } from 'c/dataService';

export default class HomePage extends LightningElement {
    recentOffers = offers;
    recentPOs = purchaseOrders.slice(0, 5);
    
    get dashboardMetrics() {
        const acceptedOffers = offers.filter(o => o.status === 'Acceptée').length;
        const pendingOffers = offers.filter(o => o.status === 'En cours d\'examen' || o.status === 'Soumise').length;
        const activePOs = purchaseOrders.filter(p => p.status === 'Émis' || p.status === 'En cours').length;
        const totalPOValue = purchaseOrders.reduce((sum, po) => sum + po.amount, 0);
        const pendingBillsValue = bills
            .filter(b => b.status === 'En attente')
            .reduce((sum, bill) => sum + bill.amount, 0);
        const overdueBillsCount = bills.filter(b => b.status === 'En retard').length;
        
        return [
            { title: "Offres Acceptées", value: acceptedOffers, icon: "utility:check", description: "Total des offres acceptées cette période." },
            { title: "Offres en attente", value: pendingOffers, icon: "utility:search", description: "Offres actuellement en cours d'examen." },
            { title: "Bons de Commande Actifs", value: activePOs, icon: "utility:paste", description: "Bons de commande émis ou en cours." },
            { title: "Valeur Totale des BC", value: `$${(totalPOValue / 1000).toFixed(1)}k`, icon: "utility:moneybag", description: "Valeur totale de tous les bons de commande." },
            { title: "Valeur des Factures en Attente", value: `$${(pendingBillsValue / 1000).toFixed(1)}k`, icon: "utility:money", description: "Valeur de toutes les factures impayées." },
            { title: "Factures en Retard", value: overdueBillsCount, icon: "utility:warning", description: "Nombre de factures après la date d'échéance." }
        ];
    }
}