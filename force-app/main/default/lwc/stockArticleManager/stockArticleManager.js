import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import getStockAtDate from '@salesforce/apex/StockArticleController.getStockAtDate';
import getStockProducts from '@salesforce/apex/StockArticleController.getStockProducts';

export default class StockArticleManager extends NavigationMixin(LightningElement) {
    @api recordId;
    @track displayRecords = [];
    @track paginatedRecords = [];
    allCurrentRecords = [];
    isHistoryMode = false;
    searchTerm = '';
    selectedDate = '';
    
    currentPage = 1;
    pageSize = 10;

    @wire(getStockProducts, { stockId: '$recordId' })
    wiredStock(result) {
        this.wiredResult = result; // Stocké pour rafraîchissement si besoin
        const { error, data } = result;
        if (data) {
            this.allCurrentRecords = data.map(r => this.processRecord(r));
            this.applyFilters();
        }
    }

    processRecord(r) {
        // En mode historique, les clés sont légèrement différentes si elles viennent de getStockAtDate
        // mais j'ai aligné les noms de clés dans l'Apex pour plus de simplicité.
        const quantite = r.Quantite__c !== undefined ? r.Quantite__c : (r.Quantite !== undefined ? r.Quantite : 0);
        const seuil = r.Seuil_d_alerte__c !== undefined ? r.Seuil_d_alerte__c : (r.SeuilAlerte !== undefined ? r.SeuilAlerte : 0);
        
        const isOutOfStock = quantite === 0;
        const isLowStock = !isOutOfStock && quantite <= seuil;
        const isStockOk = !isOutOfStock && !isLowStock;

        return {
            Id: r.Id,
            StockRef: r.Name || r.StockRef,
            ArticleName: r.Produit__r ? r.Produit__r.Name : (r.ArticleName || 'N/A'),
            Quantite: quantite,
            Date: r.Date__c || r.Date,
            StatutAlerte: r.Statut_Alerte__c || r.StatutAlerte,
            SeuilAlerte: seuil,
            rowClass: isOutOfStock ? 'row-rupture' : (isLowStock ? 'row-warning' : 'row-hover'),
            isOutOfStock: isOutOfStock,
            isLowStock: isLowStock,
            isStockOk: isStockOk
        };
    }

    handleNewRecord() {
        const defaultValues = encodeDefaultFieldValues({
            Stock__c: this.recordId
        });

        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Stock_produit__c', // Changé ici
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues
            }
        });
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value.toLowerCase();
        this.currentPage = 1;
        this.applyFilters();
    }

    async handleDateChange(event) {
        this.selectedDate = event.target.value;
        this.currentPage = 1;
        this.applyFilters();
    }

    async applyFilters() {
        let baseData = [];
        if (this.selectedDate) {
            this.isHistoryMode = true;
            try {
                // Appel Apex pour l'historique
                const historyData = await getStockAtDate({ stockId: this.recordId, targetDate: this.selectedDate });
                baseData = historyData.map(r => this.processRecord(r));
            } catch (error) { 
                console.error(error); 
            }
        } else {
            this.isHistoryMode = false;
            baseData = this.allCurrentRecords;
        }

        // Filtrage par texte
        this.displayRecords = baseData.filter(r => 
            (r.StockRef && r.StockRef.toLowerCase().includes(this.searchTerm)) || 
            (r.ArticleName && r.ArticleName.toLowerCase().includes(this.searchTerm))
        );
        
        this.updatePagination();
    }

    updatePagination() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.paginatedRecords = this.displayRecords.slice(start, end);
    }

    // Getters pour l'UI
    get totalPages() { return Math.ceil(this.displayRecords.length / this.pageSize) || 1; }
    get totalRecords() { return this.displayRecords.length; }
    get startIndex() { return this.displayRecords.length > 0 ? (this.currentPage - 1) * this.pageSize + 1 : 0; }
    get endIndex() { return Math.min(this.currentPage * this.pageSize, this.displayRecords.length); }
    get isFirstPage() { return this.currentPage === 1; }
    get isLastPage() { return this.currentPage === this.totalPages; }
    get hasResults() { return this.displayRecords.length > 0; }

    handleNextPage() { if (this.currentPage < this.totalPages) { this.currentPage++; this.updatePagination(); } }
    handlePreviousPage() { if (this.currentPage > 1) { this.currentPage--; this.updatePagination(); } }
}