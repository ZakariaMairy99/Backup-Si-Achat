import { LightningElement, api, track, wire } from 'lwc';
import getDeliveryData from '@salesforce/apex/StockDeliveryController.getDeliveryData';

export default class StockDeliveryTable extends LightningElement {
    @api recordId;
    @api selectedStockId;
    @track deliveryLines = [];

    // Getter pour renvoyer le JSON au Flow
    @api get outputData() {
        // Amélioration : Filtrer pour n'envoyer que les lignes avec une quantité à livrer
        return JSON.stringify(this.deliveryLines.filter(line => line.qtyToDeliver > 0));
    }

    @wire(getDeliveryData, { purchaseOrderId: '$recordId', stockId: '$selectedStockId' })
    wiredData({ error, data }) {
        if (data) {
            this.deliveryLines = data.map(item => {
                const requested = parseFloat(item.qtyRequested || 0);
                const inStock = parseFloat(item.qtyInStock || 0);
                const defaultQty = Math.min(requested, inStock);

                // Détermination dynamique du statut et du label
                let statusLabel = '';
                let statusClass = '';
                
                if (inStock > 0) {
                    statusLabel = 'Disponible';
                    statusClass = 'qty-pill success';
                } else if (item.stockProduitId) {
                    statusLabel = 'Rupture de stock';
                    statusClass = 'status-badge rupture';
                } else {
                    statusLabel = 'Hors stock';
                    statusClass = 'status-badge hors-stock';
                }

                return {
                    ...item,
                    hasError: false,
                    qtyInitial: item.qtyInitial,
                    qtyRequested: requested,
                    qtyInStock: inStock,
                    qtyToDeliver: defaultQty,
                    maxQty: defaultQty,
                    errorMessage: '',
                    statusLabel: statusLabel,
                    statusClass: statusClass
                };
            });
        } else if (error) {
            console.error('Erreur chargement données livraison', error);
        }
    }

    // --- LOGIQUE DE FILTRAGE POUR LE HTML ---
    
    // Filtre les lignes qui ont du stock (Quantité > 0)
    get availableLines() {
        return this.deliveryLines.filter(line => line.isInStock === true);
    }

    // Filtre les lignes qui sont à 0 en stock
    get unavailableLines() {
        return this.deliveryLines.filter(line => line.isInStock === false);
    }

    // Vérifie s'il y a des articles indisponibles pour afficher la section rouge
    get hasUnavailable() {
        return this.unavailableLines.length > 0;
    }

    // --- GESTION DES SAISIES ---

    handleQtyChange(event) {
        const lineId = event.target.dataset.id;
        const inputVal = event.target.value;
        let val = parseFloat(inputVal);
        
        // Optimisation : On trouve l'index pour éviter de mapper tout le tableau
        const index = this.deliveryLines.findIndex(item => item.lineId === lineId);
        if (index === -1) return;

        const item = { ...this.deliveryLines[index] };
        const maxAllowed = Math.min(item.qtyRequested, item.qtyInStock);

        item.hasError = false;
        item.errorMessage = '';

        // Blocage et Clamping des valeurs
        if (isNaN(val) || inputVal === '') {
            val = 0; // On autorise le vide temporaire (sera ignoré par le filter dans outputData)
        } else if (val > maxAllowed) {
            val = maxAllowed;
            item.hasError = true;
            item.errorMessage = 'Maximum autorisé : ' + maxAllowed;
        } else if (val < 0) {
            val = 0;
            item.hasError = true;
            item.errorMessage = 'Pas de quantité négative';
        }

        item.qtyToDeliver = val;
        
        // Mise à jour de la ligne spécifique
        const newLines = [...this.deliveryLines];
        newLines[index] = item;
        this.deliveryLines = newLines;

        // Rapport de validité sur l'input
        const input = event.target;
        input.setCustomValidity(item.errorMessage);
        input.reportValidity();
    }
}