import { LightningElement, wire, track } from 'lwc';
import getBudgetStats from '@salesforce/apex/BudgetStatsController.getBudgetStats';
import { loadScript } from 'lightning/platformResourceLoader';
import CHARTJS from '@salesforce/resourceUrl/ChartJs';

const COLUMNS = [
    { label: 'Nom', fieldName: 'Name' },
    { label: 'Année', fieldName: 'Year__c' },
    { label: 'Entité', fieldName: 'EntityName' },
    { label: 'Budget', fieldName: 'BudgetAmount__c', type: 'currency', typeAttributes: { currencyCode: 'MAD' } },
    { label: 'Engagé', fieldName: 'CommittedAmount__c', type: 'currency', typeAttributes: { currencyCode: 'MAD' } },
    { label: 'Reste à Engager', fieldName: 'RemainingCommittedAmount__c', type: 'currency', typeAttributes: { currencyCode: 'MAD' } },
    { label: 'Restant', fieldName: 'RemainingAmount__c', type: 'currency', typeAttributes: { currencyCode: 'MAD' } }
];

const PAGE_SIZE = 10;

export default class BudgetStats extends LightningElement {
    // Filtres
    filterYear = '';
    filterEntityId = '';
    
    @track searchYear = '';
    @track searchEntityId = null; 

    // Données
    @track stats;
    @track allRecords = [];
    @track pagedData = [];
    columns = COLUMNS;
    error;
    isLoading = true;

    // Pagination
    currentPage = 1;
    totalPages = 1;

    // Affichage
    displayBudget = '0 MAD';
    displayCommitted = '0 MAD';
    displayRemainingCommitted = '0 MAD';
    displayRemaining = '0 MAD';
    
    // Style dynamique pour le cercle
    @track ringStyle = '';

    // Chart
    chart;
    chartjsInitialized = false;

    renderedCallback() {
        if (this.chartjsInitialized) {
            return;
        }
        this.chartjsInitialized = true;
        loadScript(this, CHARTJS)
            .then(() => console.log('ChartJS loaded'))
            .catch(error => this.error = 'Erreur chargement ChartJS: ' + error);
    }

    @wire(getBudgetStats, { year: '$searchYear', entityId: '$searchEntityId', summaryOnly: false })
    wiredStats({ error, data }) {
        this.isLoading = true;
        if (data) {
            this.stats = data;
            
            // 1. Formats personnalisés
            this.displayBudget = this.formatBigNumber(data.totalBudget);
            this.displayCommitted = this.formatBigNumber(data.totalCommitted);
            this.displayRemainingCommitted = this.formatBigNumber(data.totalRemainingCommitted);
            this.displayRemaining = this.formatBigNumber(data.totalRemaining);

            // 2. Logique du Cercle (Couleur dynamique)
            let rate = data.engagementRate || 0;
            let color = '#0176d3'; // Bleu défaut
            if(rate >= 80) color = '#10b981'; // Vert
            else if(rate < 50) color = '#f59e0b'; // Orange
            
            // Création du dégradé CSS (Conic Gradient)
            this.ringStyle = `background: conic-gradient(${color} 0% ${rate}%, #e2e8f0 ${rate}% 100%);`;

            // 3. Préparer le tableau
            this.allRecords = data.records.map(rec => ({
                ...rec,
                EntityName: rec.Entity__r ? rec.Entity__r.Name : ''
            }));
            
            this.error = undefined;
            this.setupPagination();
            
            setTimeout(() => {
                this.updateChart();
            }, 0);
            
            this.isLoading = false;
        } else if (error) {
            this.error = error.body ? error.body.message : error.message;
            this.stats = undefined;
            this.isLoading = false;
        }
    }

    // --- Handlers ---
    handleYearChange(event) { this.filterYear = event.target.value; }
    handleEntityChange(event) { this.filterEntityId = event.target.value; }
    handleApplyFilters() {
        this.searchYear = this.filterYear;
        this.searchEntityId = this.filterEntityId;
        this.currentPage = 1; 
    }

    // --- Pagination ---
    setupPagination() {
        this.totalPages = Math.ceil(this.allRecords.length / PAGE_SIZE);
        this.currentPage = 1;
        this.updatePagedData();
    }
    updatePagedData() {
        const start = (this.currentPage - 1) * PAGE_SIZE;
        const end = start + PAGE_SIZE;
        this.pagedData = this.allRecords.slice(start, end);
    }
    handlePrevPage() { if (this.currentPage > 1) { this.currentPage--; this.updatePagedData(); } }
    handleNextPage() { if (this.currentPage < this.totalPages) { this.currentPage++; this.updatePagedData(); } }
    get isFirstPage() { return this.currentPage === 1; }
    get isLastPage() { return this.currentPage === this.totalPages; }

    // --- Chart ---
    updateChart() {
        if (!window.Chart || !this.stats || !this.stats.records) return;
        const canvas = this.template.querySelector('canvas.budgetChart');
        if (!canvas) return;
        const ctx = canvas.getContext('2d');

        const groupByEntity = !this.searchEntityId;
        const groupMap = {};
        this.stats.records.forEach(rec => {
            let key = groupByEntity ? (rec.Entity__r ? rec.Entity__r.Name : 'Autre') : rec.Year__c;
            if (!key) key = 'Inconnu';
            if (!groupMap[key]) groupMap[key] = { budget: 0, committed: 0 };
            groupMap[key].budget += (rec.BudgetAmount__c || 0);
            groupMap[key].committed += (rec.CommittedAmount__c || 0);
        });

        const labels = Object.keys(groupMap);
        const dataBudget = labels.map(l => groupMap[l].budget);
        const dataCommitted = labels.map(l => groupMap[l].committed);

        const config = {
            type: 'bar',
            data: {
                labels: labels,
                datasets: [
                    { label: 'Budget Total (MAD)', data: dataBudget, backgroundColor: 'rgba(54, 162, 235, 0.5)', borderColor: 'rgba(54, 162, 235, 1)', borderWidth: 1 },
                    { label: 'Engagé (MAD)', data: dataCommitted, backgroundColor: 'rgba(255, 99, 132, 0.5)', borderColor: 'rgba(255, 99, 132, 1)', borderWidth: 1 }
                ]
            },
            options: { responsive: true, maintainAspectRatio: false, scales: { y: { beginAtZero: true } } }
        };

        if (this.chart) this.chart.destroy();
        this.chart = new window.Chart(ctx, config);
    }

    // --- Utilities ---
    downloadCSV() {
        if (!this.allRecords || this.allRecords.length === 0) return;
        let rowEnd = '\n';
        let csvString = 'Name,Year,Entity,Budget,Committed,Remaining' + rowEnd;
        this.allRecords.forEach(r => {
            csvString += `"${r.Name}","${r.Year__c||''}","${r.EntityName||''}",${r.BudgetAmount__c||0},${r.CommittedAmount__c||0},${r.RemainingAmount__c||0}${rowEnd}`;
        });
        let downloadElement = document.createElement('a');
        downloadElement.href = 'data:text/csv;charset=utf-8,' + encodeURI(csvString);
        downloadElement.target = '_self';
        downloadElement.download = 'Budget_Report.csv';
        document.body.appendChild(downloadElement);
        downloadElement.click();
    }

    formatBigNumber(amount) {
        if (amount === undefined || amount === null) return '0 MAD';
        if (Math.abs(amount) >= 1000000000) return (amount / 1000000000).toFixed(1) + 'B MAD';
        if (Math.abs(amount) >= 1000000) return (amount / 1000000).toFixed(1) + 'M MAD';
        return new Intl.NumberFormat('fr-MA', { style: 'currency', currency: 'MAD' }).format(amount);
    }
}