import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/Account.Statut_de_qualification__c';

const FIELDS = [STATUS_FIELD];

export default class SupplierStatusBanner extends LightningElement {
    @api recordId;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    account;

    get status() {
        return getFieldValue(this.account.data, STATUS_FIELD);
    }

    get isQualified() {
        return this.status === 'Qualifié';
    }

    get isInProgress() {
        return this.status === 'En cours de qualification';
    }

    get isNotQualified() {
        return this.status === 'Non qualifié';
    }

    get bannerClass() {
        let baseClass = 'banner-container slds-p-around_small slds-m-bottom_x-small';
        if (this.isInProgress) {
            return `${baseClass} banner-info pulse-animation`;
        } else if (this.isNotQualified) {
            return `${baseClass} banner-error`;
        }
        return `${baseClass} banner-default`;
    }

    get iconName() {
        if (this.isInProgress) {
            return 'utility:info';
        } else if (this.isNotQualified) {
            return 'utility:error';
        }
        return 'utility:help';
    }

    get statusMessage() {
        if (this.isInProgress) {
            return 'Fournisseur En cours de qualification';
        } else if (this.isNotQualified) {
            return 'Fournisseur non qualifié';
        }
        return 'Statut inconnu';
    }

    get iconVariant() {
        if (this.isInProgress) {
            return 'info';
        } else if (this.isNotQualified) {
            return 'error';
        }
        return '';
    }
    
    get shouldRender() {
        return this.account && this.account.data && (this.isInProgress || this.isNotQualified);
    }
}