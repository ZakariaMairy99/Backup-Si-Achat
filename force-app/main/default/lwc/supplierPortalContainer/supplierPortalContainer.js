import { LightningElement, track } from 'lwc';
import { supplier } from 'c/dataService';

export default class SupplierPortalContainer extends LightningElement {
    @track activePage = 'home';
    @track pageTitle = 'Tableau de bord';
    supplier = supplier;

    pageTitles = {
        'home': 'Tableau de bord',
        'documents': 'Mes Documents',
        'offers': 'Mes Offres',
        'financials': 'Finances',
        'profile': 'Profil de l\'entreprise'
    };

    handleNavSelect(event) {
        this.activePage = event.detail.page;
        this.pageTitle = this.pageTitles[this.activePage];
    }
    
    get isHomePage() {
        return this.activePage === 'home';
    }

    get isDocumentsPage() {
        return this.activePage === 'documents';
    }

    get isOffersPage() {
        return this.activePage === 'offers';
    }

    get isFinancialsPage() {
        return this.activePage === 'financials';
    }
    
    get isProfilePage() {
        return this.activePage === 'profile';
    }
}