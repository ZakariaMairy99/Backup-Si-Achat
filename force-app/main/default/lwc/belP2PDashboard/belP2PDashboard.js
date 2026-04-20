import { LightningElement, track } from 'lwc';

export default class BelP2PDashboard extends LightningElement {
    @track isLoading = true;
    @track kpis = {};
    @track recentActions = [];
    @track categories = [];
    @track pipelineSteps = [];
    @track contratsExpirants = [];
    @track topFournisseurs = [];
    @track budgetDetails = [];
    @track facturesSummary = {};
    @track facturesStatuts = [];
    @track receptionsEnAttente = [];

    connectedCallback() {
        // Simulate server call with 1500ms delay
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this.loadFakeData();
            this.isLoading = false;
        }, 1500);
    }

    loadFakeData() {
        // KPIs
        this.kpis = {
            totalDepenses: 1450000,
            totalDepensesFormatted: '1 450 000,00 MAD',
            daEnAttente: 12,
            fournisseursQualif: 5,
            facturesRetard: 3,
            budgetPercent: 74
        };

        // Recent actions (timeline)
        this.recentActions = [
            {
                id: '1',
                type: "Demande d'achat",
                ref: 'DA-0000062',
                status: 'En attente',
                montant: '343,72 MAD',
                isUrgent: true,
                date: "Aujourd'hui",
                iconName: 'standard:opportunity',
                statusClass: 'slds-badge slds-badge_warning'
            },
            {
                id: '2',
                type: 'Bon de commande',
                ref: 'BC-0000148',
                status: 'Validé',
                montant: '128 500,00 MAD',
                isUrgent: false,
                date: "Aujourd'hui",
                iconName: 'standard:order',
                statusClass: 'slds-badge slds-badge_success'
            },
            {
                id: '3',
                type: 'Facture fournisseur',
                ref: 'FAC-0000311',
                status: 'En retard',
                montant: '67 200,00 MAD',
                isUrgent: true,
                date: 'Hier',
                iconName: 'standard:invoice_statement',
                statusClass: 'slds-badge slds-badge_error'
            },
            {
                id: '4',
                type: 'Réception',
                ref: 'REC-0000089',
                status: 'Complète',
                montant: '45 000,00 MAD',
                isUrgent: false,
                date: '03/03/2026',
                iconName: 'standard:shipment',
                statusClass: 'slds-badge slds-badge_success'
            },
            {
                id: '5',
                type: "Demande d'achat",
                ref: 'DA-0000061',
                status: 'Rejetée',
                montant: '12 870,00 MAD',
                isUrgent: false,
                date: '02/03/2026',
                iconName: 'standard:opportunity',
                statusClass: 'slds-badge slds-badge_error'
            }
        ];

        // Categories for bar chart
        this.categories = [
            { id: 'cat1', nom: 'IT & Logiciels', percent: 45, style: 'width: 45%' },
            { id: 'cat2', nom: 'Économat', percent: 25, style: 'width: 25%' },
            { id: 'cat3', nom: 'Services Généraux', percent: 15, style: 'width: 15%' },
            { id: 'cat4', nom: 'Consulting', percent: 10, style: 'width: 10%' },
            { id: 'cat5', nom: 'Autres', percent: 5, style: 'width: 5%' }
        ];

        // ===== SECTION 1: Pipeline P2P =====
        this.pipelineSteps = [
            { id: 'step1', label: "Demandes d'achat", count: 24, icon: 'utility:edit_form', isActive: true, stepClass: 'pipeline-step step-active' },
            { id: 'step2', label: 'Bons de commande', count: 18, icon: 'utility:contract', isActive: false, stepClass: 'pipeline-step' },
            { id: 'step3', label: 'Réceptions', count: 14, icon: 'utility:shipment', isActive: false, stepClass: 'pipeline-step' },
            { id: 'step4', label: 'Factures', count: 11, icon: 'utility:page', isActive: false, stepClass: 'pipeline-step' },
            { id: 'step5', label: 'Paiements', count: 8, icon: 'utility:money', isActive: false, stepClass: 'pipeline-step' }
        ];

        // ===== SECTION 2: Contrats Expirants =====
        this.contratsExpirants = [
            {
                id: 'ctr1',
                nom: 'Contrat Maintenance IT',
                fournisseur: 'SOGETEC Maroc',
                ref: 'CTR-2024-0042',
                dateExpiration: '25/03/2026',
                joursRestants: 19,
                montant: '480 000,00 MAD',
                criticite: 'critique',
                badgeClass: 'contrat-badge contrat-badge-critique',
                badgeLabel: '19 jours'
            },
            {
                id: 'ctr2',
                nom: 'Fournitures de bureau',
                fournisseur: 'Bureau Valley',
                ref: 'CTR-2024-0038',
                dateExpiration: '15/04/2026',
                joursRestants: 40,
                montant: '95 000,00 MAD',
                criticite: 'attention',
                badgeClass: 'contrat-badge contrat-badge-attention',
                badgeLabel: '40 jours'
            },
            {
                id: 'ctr3',
                nom: 'Services Nettoyage',
                fournisseur: 'CleanPro SARL',
                ref: 'CTR-2024-0035',
                dateExpiration: '02/05/2026',
                joursRestants: 57,
                montant: '156 000,00 MAD',
                criticite: 'normal',
                badgeClass: 'contrat-badge contrat-badge-normal',
                badgeLabel: '57 jours'
            },
            {
                id: 'ctr4',
                nom: 'Licence ERP',
                fournisseur: 'SAP Maroc',
                ref: 'CTR-2023-0021',
                dateExpiration: '30/05/2026',
                joursRestants: 85,
                montant: '1 200 000,00 MAD',
                criticite: 'normal',
                badgeClass: 'contrat-badge contrat-badge-normal',
                badgeLabel: '85 jours'
            }
        ];

        // ===== SECTION 3: Top 5 Fournisseurs =====
        this.topFournisseurs = [
            { id: 'f1', nom: 'SAP Maroc', montant: '1 200 000,00 MAD', percent: 100, style: 'width: 100%', rang: 1 },
            { id: 'f2', nom: 'SOGETEC Maroc', montant: '680 000,00 MAD', percent: 57, style: 'width: 57%', rang: 2 },
            { id: 'f3', nom: 'Atlas Consulting', montant: '420 000,00 MAD', percent: 35, style: 'width: 35%', rang: 3 },
            { id: 'f4', nom: 'Bureau Valley', montant: '195 000,00 MAD', percent: 16, style: 'width: 16%', rang: 4 },
            { id: 'f5', nom: 'CleanPro SARL', montant: '156 000,00 MAD', percent: 13, style: 'width: 13%', rang: 5 }
        ];

        // ===== SECTION 4: Suivi Budgétaire Détaillé =====
        this.budgetDetails = [
            { id: 'b1', direction: 'Direction IT', alloue: '2 500 000 MAD', consomme: '1 875 000 MAD', percent: 75, restant: '625 000 MAD', statusClass: 'budget-status budget-status-warning' },
            { id: 'b2', direction: 'Direction Achats', alloue: '1 800 000 MAD', consomme: '1 080 000 MAD', percent: 60, restant: '720 000 MAD', statusClass: 'budget-status budget-status-ok' },
            { id: 'b3', direction: 'Direction Générale', alloue: '800 000 MAD', consomme: '720 000 MAD', percent: 90, restant: '80 000 MAD', statusClass: 'budget-status budget-status-danger' },
            { id: 'b4', direction: 'Direction Logistique', alloue: '1 200 000 MAD', consomme: '540 000 MAD', percent: 45, restant: '660 000 MAD', statusClass: 'budget-status budget-status-ok' },
            { id: 'b5', direction: 'Direction RH', alloue: '600 000 MAD', consomme: '390 000 MAD', percent: 65, restant: '210 000 MAD', statusClass: 'budget-status budget-status-ok' }
        ];

        // ===== SECTION 5: Factures & Paiements =====
        this.facturesSummary = {
            total: 47,
            montantTotal: '3 250 000,00 MAD'
        };
        this.facturesStatuts = [
            { id: 'fs1', label: 'Payées', count: 28, montant: '1 960 000,00 MAD', percent: 60, colorClass: 'facture-dot facture-dot-payee', barStyle: 'width: 60%', barClass: 'facture-bar-fill facture-bar-payee' },
            { id: 'fs2', label: 'En attente', count: 9, montant: '680 000,00 MAD', percent: 21, colorClass: 'facture-dot facture-dot-attente', barStyle: 'width: 21%', barClass: 'facture-bar-fill facture-bar-attente' },
            { id: 'fs3', label: 'En litige', count: 4, montant: '310 000,00 MAD', percent: 10, colorClass: 'facture-dot facture-dot-litige', barStyle: 'width: 10%', barClass: 'facture-bar-fill facture-bar-litige' },
            { id: 'fs4', label: 'Échues', count: 6, montant: '300 000,00 MAD', percent: 9, colorClass: 'facture-dot facture-dot-echue', barStyle: 'width: 9%', barClass: 'facture-bar-fill facture-bar-echue' }
        ];

        // ===== SECTION 6: Réceptions en Attente =====
        this.receptionsEnAttente = [
            {
                id: 'r1',
                bcRef: 'BC-0000145',
                fournisseur: 'SOGETEC Maroc',
                description: 'Matériel Réseau - Switches & Câblage',
                montant: '245 000,00 MAD',
                datePrevue: '28/02/2026',
                joursRetard: 6,
                isLate: true,
                statusLabel: '6 jours de retard',
                statusClass: 'reception-status reception-status-late'
            },
            {
                id: 'r2',
                bcRef: 'BC-0000147',
                fournisseur: 'Bureau Valley',
                description: 'Fournitures de bureau Q1 2026',
                montant: '32 500,00 MAD',
                datePrevue: '04/03/2026',
                joursRetard: 2,
                isLate: true,
                statusLabel: '2 jours de retard',
                statusClass: 'reception-status reception-status-late'
            },
            {
                id: 'r3',
                bcRef: 'BC-0000149',
                fournisseur: 'Atlas Consulting',
                description: 'Prestation Audit Interne',
                montant: '180 000,00 MAD',
                datePrevue: '10/03/2026',
                joursRetard: 0,
                isLate: false,
                statusLabel: 'Dans 4 jours',
                statusClass: 'reception-status reception-status-upcoming'
            },
            {
                id: 'r4',
                bcRef: 'BC-0000150',
                fournisseur: 'DataCenter Maroc',
                description: 'Serveurs & Stockage Cloud',
                montant: '520 000,00 MAD',
                datePrevue: '15/03/2026',
                joursRetard: 0,
                isLate: false,
                statusLabel: 'Dans 9 jours',
                statusClass: 'reception-status reception-status-upcoming'
            }
        ];
    }
}