import { LightningElement, track, wire } from 'lwc';
import getOpenTenders from '@salesforce/apex/SupplierPortalController.getOpenTenders';
import getRecentSubmissions from '@salesforce/apex/SupplierPortalController.getRecentSubmissions';
import { NavigationMixin } from 'lightning/navigation';

export default class SupplierHomeDashboard extends NavigationMixin(LightningElement) {
    @track tenders = [];
    @track recentSubmissions = [];
    @track error;
    @track isLoading = false;

    @wire(getRecentSubmissions)
    wiredSubmissions({ error, data }) {
        if (data) {
            this.recentSubmissions = data;
        } else if (error) {
            console.error('Error fetching recent submissions:', error);
        }
    }

    connectedCallback() {
        this.isLoading = true;
        getOpenTenders()
            .then(result => {
                this.tenders = result;
                this.error = undefined;
            })
            .catch(error => {
                this.error = error;
                this.tenders = [];
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleNavigateToAO(event) {
        const recordId = event.target.dataset.id;
        if (recordId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recordId,
                    objectApiName: 'Appel_Offres__c',
                    actionName: 'view'
                }
            });
        }
    }

    handleNavigateToSubmission(event) {
        const submissionId = event.target.dataset.id;
        if (submissionId) {
            this[NavigationMixin.Navigate]({
                type: 'comm__namedPage',
                attributes: {
                    name: 'Soumission_Detail_1__c'
                },
                state: {
                    recordId: submissionId
                }
            });
        }
    }
}