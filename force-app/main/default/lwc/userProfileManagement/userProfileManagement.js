import { LightningElement, track } from 'lwc';

export default class UserProfileManagement extends LightningElement {
    @track activeTab = 'info';

    get isInfoTabActive() {
        return this.activeTab === 'info';
    }

    get isCompanyTabActive() {
        return this.activeTab === 'company';
    }

    get isSecurityTabActive() {
        return this.activeTab === 'security';
    }

    get infoTabClass() {
        return `tab ${this.activeTab === 'info' ? 'active' : ''}`;
    }

    get companyTabClass() {
        return `tab ${this.activeTab === 'company' ? 'active' : ''}`;
    }

    get securityTabClass() {
        return `tab ${this.activeTab === 'security' ? 'active' : ''}`;
    }

    handleTabChange(event) {
        this.activeTab = event.currentTarget.dataset.tab;
    }

    handleSave() {
        // Logic to save the data
        console.log('Data saved successfully');
    }
}