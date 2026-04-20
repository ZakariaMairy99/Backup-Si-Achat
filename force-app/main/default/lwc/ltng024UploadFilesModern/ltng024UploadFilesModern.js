import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getFiles from '@salesforce/apex/UploadFileController.getFiles';
import renameLastFileToMatchMdt from '@salesforce/apex/UploadFileController.renameLastFileToMatchMdt';
import deleteContentDocument from '@salesforce/apex/UploadFileController.deleteContentDocument';

export default class Ltng024UploadFilesModern extends NavigationMixin(LightningElement) {
    _recordId;
    _objectApiName;

    @track files = [];
    @track visibleFiles = [];
    @track isLoading = false;

    searchTerm = '';
    activeFilter = 'all';
    sortValue = 'labelAsc';
    initialized = false;
    contextKey;

    sortOptions = [
        { label: 'Nom (A-Z)', value: 'labelAsc' },
        { label: 'Nom (Z-A)', value: 'labelDesc' },
        { label: 'Status (uploaded first)', value: 'statusUploaded' },
        { label: 'Status (pending first)', value: 'statusPending' }
    ];

    @api
    set recordId(value) {
        this._recordId = value;
        this.initializeIfReady();
    }

    get recordId() {
        return this._recordId;
    }

    @api
    set objectApiName(value) {
        this._objectApiName = value;
        this.initializeIfReady();
    }

    get objectApiName() {
        return this._objectApiName;
    }

    get totalCount() {
        return this.files.length;
    }

    get uploadedCount() {
        return this.files.filter((file) => file.alreadyUploaded).length;
    }

    get pendingCount() {
        return this.totalCount - this.uploadedCount;
    }

    get hasVisibleFiles() {
        return this.visibleFiles.length > 0;
    }

    get summaryText() {
        return `${this.uploadedCount} uploaded on ${this.totalCount} expected documents`;
    }

    get statusCards() {
        const cards = [
            {
                value: 'all',
                label: 'All Documents',
                count: this.totalCount,
                icon: 'utility:files'
            },
            {
                value: 'uploaded',
                label: 'Uploaded',
                count: this.uploadedCount,
                icon: 'utility:success'
            },
            {
                value: 'pending',
                label: 'Pending',
                count: this.pendingCount,
                icon: 'utility:clock'
            }
        ];

        return cards.map((card) => ({
            ...card,
            className: `status-card ${this.activeFilter === card.value ? 'status-card--active' : ''}`
        }));
    }

    initializeIfReady() {
        if (!this._recordId || !this._objectApiName) {
            return;
        }

        const nextContextKey = `${this._recordId}-${this._objectApiName}`;
        if (this.initialized && this.contextKey === nextContextKey) {
            return;
        }

        this.contextKey = nextContextKey;
        this.initialized = true;
        this.loadFiles();
    }

    async loadFiles() {
        this.isLoading = true;
        try {
            const result = await getFiles({
                recordId: this._recordId,
                objectApiName: this._objectApiName
            });

            this.files = (result || []).map((file, index) => this.normalizeFile(file, index));
            this.applyFilters();
        } catch (error) {
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    normalizeFile(file, index) {
        const alreadyUploaded = Boolean(file.alreadyUploaded);
        return {
            ...file,
            key: `${file.fileLabel || 'file'}-${index}`,
            alreadyUploaded,
            statusLabel: alreadyUploaded ? 'Uploaded' : 'Pending',
            statusClass: alreadyUploaded ? 'status-pill status-pill--ok' : 'status-pill status-pill--pending'
        };
    }

    applyFilters() {
        let next = [...this.files];

        if (this.activeFilter === 'uploaded') {
            next = next.filter((file) => file.alreadyUploaded);
        } else if (this.activeFilter === 'pending') {
            next = next.filter((file) => !file.alreadyUploaded);
        }

        const normalizedSearch = this.searchTerm.trim().toLowerCase();
        if (normalizedSearch) {
            next = next.filter((file) => (file.fileLabel || '').toLowerCase().includes(normalizedSearch));
        }

        next.sort((left, right) => {
            const leftLabel = (left.fileLabel || '').toLowerCase();
            const rightLabel = (right.fileLabel || '').toLowerCase();

            if (this.sortValue === 'labelDesc') {
                return rightLabel.localeCompare(leftLabel);
            }

            if (this.sortValue === 'statusUploaded') {
                if (left.alreadyUploaded === right.alreadyUploaded) {
                    return leftLabel.localeCompare(rightLabel);
                }
                return left.alreadyUploaded ? -1 : 1;
            }

            if (this.sortValue === 'statusPending') {
                if (left.alreadyUploaded === right.alreadyUploaded) {
                    return leftLabel.localeCompare(rightLabel);
                }
                return left.alreadyUploaded ? 1 : -1;
            }

            return leftLabel.localeCompare(rightLabel);
        });

        this.visibleFiles = next;
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value || '';
        this.applyFilters();
    }

    handleSortChange(event) {
        this.sortValue = event.detail.value;
        this.applyFilters();
    }

    handleFilterChange(event) {
        this.activeFilter = event.currentTarget.dataset.filter;
        this.applyFilters();
    }

    async handleRefresh() {
        await this.loadFiles();
    }

    async handleUploadFinished(event) {
        const fileKey = event.target.name;
        const selectedFile = this.files.find((file) => file.key === fileKey);

        if (!selectedFile) {
            this.showToast('Error', 'Unable to resolve uploaded document.', 'error');
            return;
        }

        this.isLoading = true;
        try {
            const updatedFile = await renameLastFileToMatchMdt({
                recordId: this._recordId,
                objectApiName: this._objectApiName,
                fileWrapper: this.toApexFileWrapper(selectedFile)
            });

            this.showToast(
                'Success',
                updatedFile?.finishUploadSuccessMessage || 'File uploaded successfully.',
                'success'
            );

            await this.loadFiles();
        } catch (error) {
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleDelete(event) {
        const contentDocumentId = event.currentTarget.dataset.id;

        if (!contentDocumentId) {
            return;
        }

        // eslint-disable-next-line no-alert
        const confirmed = window.confirm('Are you sure you want to delete this file?');
        if (!confirmed) {
            return;
        }

        this.isLoading = true;
        try {
            await deleteContentDocument({ contentDocumentId });
            this.showToast('Success', 'File deleted successfully.', 'success');
            await this.loadFiles();
        } catch (error) {
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handlePreview(event) {
        const contentDocumentId = event.currentTarget.dataset.id;

        if (!contentDocumentId) {
            return;
        }

        this[NavigationMixin.Navigate](
            {
                type: 'standard__namedPage',
                attributes: {
                    pageName: 'filePreview'
                },
                state: {
                    selectedRecordId: contentDocumentId
                }
            },
            false
        );
    }

    toApexFileWrapper(file) {
        return {
            fileLabel: file.fileLabel,
            finishUploadSuccessMessage: file.finishUploadSuccessMessage,
            fieldAPIName: file.fieldAPIName,
            alreadyUploaded: file.alreadyUploaded,
            contentDocumentId: file.contentDocumentId
        };
    }

    getErrorMessage(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map((item) => item.message).join(', ');
        }

        if (typeof error?.body?.message === 'string') {
            return error.body.message;
        }

        if (typeof error?.message === 'string') {
            return error.message;
        }

        return 'Unexpected error. Please contact your administrator.';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}