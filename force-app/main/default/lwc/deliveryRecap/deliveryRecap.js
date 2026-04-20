/*import { LightningElement, api, track } from 'lwc';

export default class DeliveryRecap extends LightningElement {
    @track _allLines = [];

    @api 
    get allLines() {
        return this._allLines;
    }
    set allLines(value) {
        if (value) {
            try {
                this._allLines = typeof value === 'string' ? JSON.parse(value) : value;
            } catch (e) {
                console.error('Error parsing allLines in DeliveryRecap', e);
                this._allLines = [];
            }
        }
    }

    // Articles qui vont être livrés (Quantité saisie > 0)
    get deliveredItems() {
        return this._allLines.filter(item => item.qtyToDeliver > 0);
    }

    // Articles qui ne sont pas totalement livrés (Reliquats / Hors Stock)
    get missingItems() {
        return this._allLines.filter(item => (item.qtyRequested - (item.qtyToDeliver || 0)) > 0);
    }

    get hasDeliveredItems() {
        return this.deliveredItems.length > 0;
    }

    get hasMissingItems() {
        return this.missingItems.length > 0;
    }

    // Formattage pour l'affichage UX
    get formattedDeliveredItems() {
        return this.deliveredItems.map(item => {
            const remainingAfter = item.qtyRequested - item.qtyToDeliver;
            return {
                ...item,
                initialQty: item.qtyInitial,
                deliveredNow: item.qtyToDeliver,
                remainingAfter: remainingAfter > 0 ? remainingAfter : 0,
                hasRemaining: remainingAfter > 0,
                remainingClass: remainingAfter > 0 ? 'qty-label warning-text' : 'qty-label success-text'
            };
        });
    }

    get formattedMissingItems() {
        return this.missingItems.map(item => {
            const missingQty = item.qtyRequested - (item.qtyToDeliver || 0);
            
            let status = '';
            if (!item.stockProduitId) {
                status = 'Hors stock';
            } else if (item.qtyInStock <= 0) {
                status = 'Stock insuffisant';
            } else {
                status = 'En stock (insuffisant)';
            }

            return {
                ...item,
                missingQty: missingQty,
                stockStatus: status,
                reason: item.qtyToDeliver > 0 ? 'Livraison partielle' : 'Hors stock / En attente'
            };
        });
    }
}*/
import { LightningElement, api, track } from 'lwc';

export default class DeliveryRecap extends LightningElement {
    @track _allLines = [];

    @api 
    get allLines() {
        return this._allLines;
    }
    set allLines(value) {
        if (value) {
            try {
                // Gestion si le flow envoie une String ou un Objet
                this._allLines = typeof value === 'string' ? JSON.parse(value) : value;
            } catch (e) {
                console.error('Error parsing allLines', e);
            }
        }
    }

    get deliveredItems() {
        return this._allLines.filter(item => item.qtyToDeliver > 0);
    }

    get missingItems() {
        // Filtre : Uniquement si reliquat ET stock insuffisant ou inexistant
        return this._allLines.filter(item => {
            const requested = parseFloat(item.qtyRequested || 0);
            const delivered = parseFloat(item.qtyToDeliver || 0);
            const inStock = parseFloat(item.qtyInStock || 0);
            
            const hasRemainder = (requested - delivered) > 0;
            const isStockIssue = !item.stockProduitId || inStock < requested;

            return hasRemainder && isStockIssue;
        });
    }

    get hasDeliveredItems() { return this.deliveredItems.length > 0; }
    get hasMissingItems() { return this.missingItems.length > 0; }

    get formattedDeliveredItems() {
        return this.deliveredItems.map(item => {
            const deliveredNow = parseFloat(item.qtyToDeliver || 0);
            const remainingAfter = parseFloat(item.qtyRequested || 0) - deliveredNow;
            return {
                ...item,
                initialQty: item.qtyInitial,
                deliveredNow: deliveredNow,
                remainingAfter: remainingAfter > 0 ? remainingAfter : 0,
                remainingClass: remainingAfter > 0 ? 'qty-label warning-text' : 'qty-label success-text'
            };
        });
    }

    get formattedMissingItems() {
        return this.missingItems.map(item => {
            const missingQty = parseFloat(item.qtyRequested || 0) - parseFloat(item.qtyToDeliver || 0);
            let status = !item.stockProduitId ? 'Hors stock' : 'Stock insuffisant';
            return {
                ...item,
                missingQty: missingQty,
                stockStatus: status,
                reason: item.qtyToDeliver > 0 ? 'Livraison partielle' : 'Rupture de stock'
            };
        });
    }
}