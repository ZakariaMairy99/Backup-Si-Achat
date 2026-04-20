import { LightningElement, api, wire } from 'lwc';
import getStockArticles from '@salesforce/apex/StockManagerController.getStockArticles';

export default class StockEntryRow extends LightningElement {
    @api recordId; 
    @api articleId; 
    @api quantity;

    articleOptions = [];

    @wire(getStockArticles, { stockId: '$recordId' })
    wiredArticles({ error, data }) {
        if (data) {
            this.articleOptions = data;
        } else if (error) {
            console.error('Erreur chargement articles', error);
        }
    }

    connectedCallback() {
        // Preview mode for Flow Builder
        if (!this.recordId) {
            this.articleOptions = [
                { label: 'Exemple Article (Mode Aperçu)', value: 'dummy_id' }
            ];
            if (!this.quantity) {
                this.quantity = 1; 
            }
        }
    }

    handleArticleChange(event) {
        this.articleId = event.detail.value;
        this.dispatchEvent(new CustomEvent('valuechange', {
            detail: { articleId: this.articleId }
        }));
    }

    handleQuantityChange(event) {
        this.quantity = parseInt(event.detail.value, 10);
        this.dispatchEvent(new CustomEvent('valuechange', {
            detail: { quantity: this.quantity }
        }));
    }

    // VALIDATION LOGIC (Required for Flow)
    @api
    validate() {
        // Check Article
        if (!this.articleId) {
            return { 
                isValid: false, 
                errorMessage: 'Veuillez sélectionner un article.' 
            };
        }

        // Check Quantity
        if (!this.quantity || this.quantity <= 0) {
            return { 
                isValid: false, 
                errorMessage: 'Veuillez saisir une quantité valide (minimum 1).' 
            };
        }

        // Both Valid
        return { isValid: true };
    }
}