import { LightningElement, api, wire, track } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import getSubmissionDetails from '@salesforce/apex/SupplierPortalController.getSubmissionDetails';
import getSubmissionFiles from '@salesforce/apex/SupplierPortalController.getSubmissionFiles';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import COMMUNITY_BASE_PATH from '@salesforce/community/basePath';

export default class TenderSubmission extends NavigationMixin(LightningElement) {
    @track recordId;
    @api isReadOnly = false;
    
    tender;
    submissionStatus;
    submissionDate;
    submissionFiles = [];
    isLoading = false;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference && currentPageReference.state.recordId) {
            this.recordId = currentPageReference.state.recordId;
            this.fetchData();
        }
    }

    @wire(getSubmissionFiles, { submissionId: '$recordId' })
    wiredFiles({ error, data }) {
        if (data) {
            this.submissionFiles = data.map(doc => {
                const cleanBasePath = COMMUNITY_BASE_PATH.endsWith('/') ? COMMUNITY_BASE_PATH.slice(0, -1) : COMMUNITY_BASE_PATH;
                const downloadUrl = `${cleanBasePath}/sfc/servlet.shepherd/document/download/${doc.ContentDocumentId}`;
                return {
                    ...doc,
                    downloadUrl: downloadUrl
                };
            });
        }
    }

    fetchData() {
        if (!this.recordId) return;
        this.isLoading = true;
        getSubmissionDetails({ submissionId: this.recordId })
            .then(result => {
                this.tender = result.tenderRecord;
                this.submissionStatus = result.submissionStatus;
                this.submissionDate = result.submissionDate;
                
                if (this.submissionStatus === 'Soumis') {
                    this.isReadOnly = true;
                }
                this.isLoading = false;
            })
            .catch(error => {
                this.isLoading = false;
                console.error('Error fetching submission details', error);
            });
    }

    get acceptedFormats() {
        return ['.pdf', '.png', '.jpg', '.jpeg', '.doc', '.docx', '.xls', '.xlsx'];
    }

    get statusBadgeClass() {
        const baseClass = 'slds-badge ';
        if (this.submissionStatus === 'Soumis') return baseClass + 'slds-theme_success';
        return baseClass + 'slds-theme_warning';
    }

    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Succès',
                message: uploadedFiles.length + ' fichiers uploadés avec succès.',
                variant: 'success'
            })
        );
        // Refresh logic would go here
    }

    handleSubmit() {
        // Here we would call an Apex method to change status to 'Soumis'
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Succès',
                message: 'Votre dossier a été soumis avec succès.',
                variant: 'success'
            })
        );
        this.isReadOnly = true;
        this.submissionStatus = 'Soumis';
    }
}