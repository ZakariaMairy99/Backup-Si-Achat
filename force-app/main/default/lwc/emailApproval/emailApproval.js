import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRecordDetails from '@salesforce/apex/ExternalApprovalController.getRecordDetails';
import sendExternalApprovalEmail from '@salesforce/apex/ExternalApprovalController.sendExternalApprovalEmail';
import getObjectLabel from '@salesforce/apex/ObjectLabelHelper.getObjectLabel';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';

export default class EmailApproval extends LightningElement {
    @api recordId;
    @api objectApiName;
    @api availableFields; // comma-separated field API names
    @api availableRelatedLists; // comma-separated related list API names

    @track showEmailInput = false;
    @track showSpinner = false;
    @track approverEmail = '';
    @track expirationDate;
    @track fieldOptions = [];
    @track selectedFields = [];
    @track relatedListOptions = [];
    @track selectedRelatedLists = [];
    @track objectLabel;

    connectedCallback() {
        this.fetchObjectLabel();
    }

    fetchObjectLabel() {
        getObjectLabel({ objectApiName: this.objectApiName })
            .then(label => {
                this.objectLabel = label;
            })
            .catch(error => {
                console.error('Error fetching object label:', error);
                this.objectLabel = this.objectApiName; // Fallback to API name
                this.showToast('Error', 'Failed to fetch object label. Using API name instead.', 'error');
            });
    }

    // Wire object info to retrieve field metadata and relationship labels
    @wire(getObjectInfo, { objectApiName: '$objectApiName' })
    wiredObjectInfo({ error, data }) {
        if (data) {
            this.objectInfo = data;
            console.log('Object Info:', this.objectInfo);
            this.initializeOptions();
        } else if (error) {
            console.error('Error loading object info:', error);
            this.handleError(error);
        }
    }
    
    initializeOptions() {
        this.initializeFieldOptions();
        this.initializeRelatedListOptions();
    }
    
    initializeFieldOptions() {
        if (this.availableFields && this.objectInfo) {
            const fields = this.availableFields.split(',').map(field => field.trim());
            this.fieldOptions = fields.map(fieldApiName => ({
                label: this.objectInfo.fields[fieldApiName]?.label || fieldApiName, // Use field label or API name as fallback
                value: fieldApiName
            }));
            console.log('Field Options with Labels:', this.fieldOptions);
        }
    }
    
    initializeRelatedListOptions() {
        if (this.availableRelatedLists && this.objectInfo) {
            const relatedLists = this.availableRelatedLists.split(',').map(list => list.trim());
            this.relatedListOptions = relatedLists.map(listApiName => {
                const relatedListInfo = this.objectInfo.childRelationships.find(
                    relationship => relationship.relationshipName === listApiName
                );
                return {
                    label: relatedListInfo ? relatedListInfo.label : this.formatLabel(listApiName),
                    value: listApiName
                };
            });
            console.log('Related List Options with Labels:', this.relatedListOptions);
        }
    }

    labelCache = {};

    formatLabel(str) {
        const formattedString = str;
        this.getObjectLabel(formattedString)
            .then(label => {
                this.labelCache[str] = label; // Store the label in cache
            })
            .catch(error => {
                console.error('Error fetching label:', error);
            });

        return formattedString; // Return the formatted string as fallback
    }

    async getObjectLabel(apiName) {
        // Check if the label is already cached
        if (this.labelCache[apiName]) {
            return this.labelCache[apiName]; // Return cached label
        }

        try {
            const label = await getObjectLabel({ apiName }); 
            return label; // Return the label retrieved from Apex
        } catch (error) {
            console.error('Error fetching object label:', error);
            throw error; // Throw error for further handling if needed
        }
    }

    validateInputs() {
        const inputsValid = [
            this.approverEmail,
            this.expirationDate,
            this.selectedFields.length > 0
        ].every(Boolean);
        
        if (!inputsValid) {
            this.showToast('Error', 'Please fill in all required fields and select at least one field to display', 'error');
            return false;
        }
        
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        if (!emailRegex.test(this.approverEmail)) {
            this.showToast('Error', 'Please enter a valid email address', 'error');
            return false;
        }
        
        const expirationDate = new Date(this.expirationDate);
        if (expirationDate <= new Date()) {
            this.showToast('Error', 'Expiration date must be in the future', 'error');
            return false;
        }
        
        return true;
    }

    // Event handlers
    handleRequestClick() {
        this.showEmailInput = true;
    }
    
    handleEmailChange(event) {
        this.approverEmail = event.target.value;
    }
    
    handleExpirationChange(event) {
        this.expirationDate = event.target.value;
    }
    
    handleFieldSelection(event) {
        this.selectedFields = event.detail.value;
        console.log('Selected Fields:', this.selectedFields);
    }
    
    handleRelatedListSelection(event) {
        this.selectedRelatedLists = event.detail.value;
        console.log('Selected Related Lists:', this.selectedRelatedLists);
    }
    
    handleCancelClick() {
        this.resetForm();
    }
    
    async handleSendClick() {
        if (!this.validateInputs()) {
            return;
        }
        
        this.showSpinner = true;
        
        try {
            const recordDetails = await getRecordDetails({
                recordId: this.recordId,
                selectedFields: this.selectedFields,
                selectedRelatedLists: this.selectedRelatedLists
            });
            
            const formattedRecordDetails = this.formatRecordDetailsWithLabels(recordDetails);
            
            await sendExternalApprovalEmail({
                recordId: this.recordId,
                approverEmail: this.approverEmail,
                supplierName: recordDetails.mainRecord.Name,
                expirationDate: this.expirationDate,
                recordDetails: JSON.stringify(formattedRecordDetails)
            });
            
            this.showToast('Success', 'Approval request sent successfully', 'success');
            this.resetForm();
        } catch (error) {
            console.error('Error sending approval request:', error);
            this.handleError(error);
        } finally {
            this.showSpinner = false;
        }
    }
    
    formatRecordDetailsWithLabels(recordDetails) {
        const formatted = { ...recordDetails };
        
        if (formatted.mainRecord) {
            const formattedFields = {};
            Object.entries(formatted.mainRecord).forEach(([key, value]) => {
                const fieldLabel = this.objectInfo.fields[key]?.label || key; // Get field label or fallback to API name
                formattedFields[fieldLabel] = value;
            });
            formatted.mainRecord = formattedFields;
        }
        
        // Apply the same for related records if necessary
        
        return formatted;
    }
    
    handleError(error) {
        this.showToast('Error', error.body.message || error.message, 'error');
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant,
        });
        this.dispatchEvent(event);
    }

    resetForm() {
        this.showEmailInput = false;
        this.approverEmail = '';
        this.expirationDate = '';
        this.selectedFields = [];
        this.selectedRelatedLists = [];
    }
}