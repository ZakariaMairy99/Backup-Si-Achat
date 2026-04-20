import { LightningElement, wire, track } from 'lwc';
import getBudgetByStatus from '@salesforce/apex/BudgetPieChartController.getBudgetByStatus';
import { loadScript } from 'lightning/platformResourceLoader';
import CHARTJS from '@salesforce/resourceUrl/ChartJs';

export default class BudgetPieChart extends LightningElement {
    @track processedData = [];
    chart;
    chartjsInitialized = false;
    error;
    isLoading = true;

    // --- COULEURS STANDARD SALESFORCE (SLDS) ---
    COLOR_MAP = {
        'Actif': '#002651',    // SLDS Green (Success)
        'Inactif': '#0057B4',  // SLDS Grey (Neutral)
        'Expiré': '#008DFF'    // SLDS Red (Error)
    };
    
    // Bleu standard Salesforce par défaut si autre statut
    DEFAULT_COLOR = '#0176D3'; 

    renderedCallback() {
        if (this.chartjsInitialized) return;
        this.chartjsInitialized = true;

        loadScript(this, CHARTJS)
            .then(() => {
                if (this.processedData && this.processedData.length > 0) {
                    this.drawChart();
                }
            })
            .catch(err => {
                this.error = 'Erreur chargement ChartJS';
            });
    }

    @wire(getBudgetByStatus)
    wiredBudgetStats({ error, data }) {
        this.isLoading = true;
        if (data) {
            // Calcul du total pour les %
            const total = data.reduce((acc, curr) => acc + (curr.value || 0), 0);

            this.processedData = data.map(item => {
                const color = this.COLOR_MAP[item.label] || this.DEFAULT_COLOR;
                const percentVal = total > 0 ? ((item.value / total) * 100) : 0;
                
                return {
                    ...item,
                    color: color,
                    percentageRaw: percentVal, // Gardé en nombre pour les calculs
                    percentageDisplay: percentVal.toFixed(1) + '%', // Pour l'affichage
                    styleColor: `background-color: ${color}`,
                    styleTextColor: `color: ${color}`
                };
            });

            this.error = undefined;
            setTimeout(() => { this.drawChart(); }, 0);
            this.isLoading = false;
        } else if (error) {
            this.error = error.body ? error.body.message : error.message;
            this.processedData = undefined;
            this.isLoading = false;
        }
    }

    get isEmpty() {
        return !this.processedData || this.processedData.length === 0;
    }

    drawChart() {
        if (!window.Chart || !this.processedData || this.processedData.length === 0) return;

        const canvas = this.template.querySelector('canvas.pieChart');
        if (!canvas) return;

        const ctx = canvas.getContext('2d');
        const labels = this.processedData.map(d => d.label);
        const values = this.processedData.map(d => d.value);
        const bgColors = this.processedData.map(d => d.color);
        const percentages = this.processedData.map(d => d.percentageDisplay);
        const percentagesRaw = this.processedData.map(d => d.percentageRaw);

        // --- PLUGIN PERSONNALISÉ POUR DESSINER LE TEXTE ---
        const textOnPiePlugin = {
            id: 'textOnPie',
            afterDatasetsDraw(chart) {
                const { ctx, data } = chart;
                ctx.save();
                
                // Style du texte
                ctx.font = 'bold 12px "Salesforce Sans", sans-serif';
                ctx.fillStyle = 'white'; // Texte en blanc
                ctx.textAlign = 'center';
                ctx.textBaseline = 'middle';

                const meta = chart.getDatasetMeta(0);
                
                meta.data.forEach((element, index) => {
                    // On n'affiche pas le texte si la part est trop petite (< 5%)
                    if (percentagesRaw[index] < 5) return;

                    // Calcul de la position du texte (centre de l'arc)
                    const position = element.tooltipPosition();
                    
                    // Dessiner le pourcentage
                    ctx.fillText(percentages[index], position.x, position.y);
                });
                ctx.restore();
            }
        };

        const config = {
            type: 'pie',
            data: {
                labels: labels,
                datasets: [{
                    data: values,
                    backgroundColor: bgColors,
                    borderWidth: 1,
                    borderColor: '#ffffff', // Bordure blanche pour séparer les parts
                    hoverOffset: 4
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        display: false // On garde notre légende HTML à côté
                    },
                    tooltip: {
                        callbacks: {
                            label: function(context) {
                                let val = context.raw;
                                let formattedVal = val >= 1000000 
                                    ? (val / 1000000).toFixed(1) + 'M MAD'
                                    : new Intl.NumberFormat('fr-MA', { style: 'currency', currency: 'MAD' }).format(val);
                                return ` ${context.label}: ${formattedVal}`;
                            }
                        }
                    }
                }
            },
            // Ajout du plugin ici
            plugins: [textOnPiePlugin]
        };

        if (this.chart) {
            this.chart.destroy();
        }
        this.chart = new window.Chart(ctx, config);
    }
}