import { LightningElement, track } from 'lwc';
import { purchaseOrders, bills } from 'c/dataService';

export default class FinancialsPage extends LightningElement {
    @track activeTab = 'po';
    purchaseOrders = purchaseOrders;
    bills = bills;

    handleTabClick(event) {
        this.activeTab = event.currentTarget.dataset.tab;
        
        // Update tab focus and styling
        this.template.querySelectorAll('.slds-tabs_default__item').forEach(tab => {
            const link = tab.querySelector('.slds-tabs_default__link');
            if (tab.dataset.tab === this.activeTab) {
                tab.classList.add('slds-is-active');
                link.setAttribute('aria-selected', 'true');
            } else {
                tab.classList.remove('slds-is-active');
                link.setAttribute('aria-selected', 'false');
            }
        });
    }

    get isPoTabActive() {
        return this.activeTab === 'po';
    }

    get isBillTabActive() {
        return this.activeTab === 'bill';
    }

    get poTabContentClass() {
        return `slds-tabs_default__content ${this.isPoTabActive ? 'slds-show' : 'slds-hide'}`;
    }

    get billTabContentClass() {
        return `slds-tabs_default__content ${this.isBillTabActive ? 'slds-show' : 's'}`;
    }

    renderedCallback() {
        // Set initial active tab on first render
        const initialTab = this.template.querySelector(`[data-tab="${this.activeTab}"]`);
        if (initialTab && !initialTab.classList.contains('slds-is-active')) {
            initialTab.classList.add('slds-is-active');
        }
    }
}