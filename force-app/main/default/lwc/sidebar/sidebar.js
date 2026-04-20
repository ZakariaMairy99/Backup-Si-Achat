import { LightningElement, api } from 'lwc';

export default class Sidebar extends LightningElement {
    @api activePage;

    get navItems() {
        return [
            { page: 'home', icon: 'utility:home', label: 'Accueil' },
            { page: 'documents', icon: 'utility:file', label: 'Mes Documents' },
            { page: 'offers', icon: 'utility:paste', label: 'Mes Offres' },
            { page: 'financials', icon: 'utility:moneybag', label: 'Finances' },
            { page: 'profile', icon: 'utility:user', label: 'Profil de l\'entreprise' },
        ].map(item => ({
            ...item,
            itemClass: `slds-nav-vertical__action ${this.activePage === item.page ? 'slds-is-active' : ''}`,
            isCurrent: this.activePage === item.page ? 'page' : false
        }));
    }

    handleSelect(event) {
        const selectedPage = event.currentTarget.dataset.page;
        this.dispatchEvent(new CustomEvent('navselect', {
            detail: {
                page: selectedPage
            }
        }));
    }
}