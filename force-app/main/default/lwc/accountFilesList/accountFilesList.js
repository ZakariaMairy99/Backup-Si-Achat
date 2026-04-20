// FICHIER : accountFilesList.js
import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getFilesForRecord from '@salesforce/apex/AccountFilesController.getFilesForRecord';
import updateFileTitle from '@salesforce/apex/AccountFilesController.updateFileTitle';

export default class AccountFilesList extends NavigationMixin(LightningElement) {
    @api recordId;
    @track files = [];
    @track isModalOpen = false;
    @track isStepRename = false;
    @track customTitle = '';
    @track uploadedDocId = '';
    
    wiredFilesResult;

    @wire(getFilesForRecord, { recordId: '$recordId', extensionFilter: '' })
    wiredFiles(result) {
        this.wiredFilesResult = result;
        if (result.data) {
            this.files = result.data.map(f => ({
                ...f,
                icon: this.getIcon(f.fileExtension),
                formattedDate: new Date(f.lastModifiedDate).toLocaleDateString('fr-FR', {
                    day: '2-digit', month: '2-digit', year: 'numeric'
                })
            }));
        }
    }

    getIcon(ext) {
        const lowerExt = (ext || '').toLowerCase();
        if (lowerExt === 'pdf') return 'doctype:pdf';
        if (['jpg', 'jpeg', 'png', 'gif'].includes(lowerExt)) return 'doctype:image';
        return 'doctype:attachment';
    }

    handleOpenUpload() {
        this.isModalOpen = true;
        this.isStepRename = false;
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }

    handleUploadFinished(event) {
        const file = event.detail.files[0];
        this.uploadedDocId = file.documentId;
        this.customTitle = file.name.split('.').slice(0, -1).join('.');
        this.isStepRename = true; 
    }

    handleTitleChange(event) {
        this.customTitle = event.target.value;
    }

    // C'EST ICI : Pas de "public static void" en JavaScript !
    async saveTitle() {
        if (!this.customTitle) return;

        try {
            // On appelle la méthode Apex importée en haut du fichier
            await updateFileTitle({ 
                contentDocumentId: this.uploadedDocId, 
                newTitle: this.customTitle 
            });
            
            this.dispatchEvent(new ShowToastEvent({
                title: 'Succès',
                message: 'Titre mis à jour',
                variant: 'success'
            }));

            this.handleCloseModal();
            return refreshApex(this.wiredFilesResult);
        } catch (error) {
            console.error(error);
        }
    }

    handlePreview(event) {
        const docId = event.target.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__namedPage',
            attributes: { pageName: 'filePreview' },
            state: { selectedRecordId: docId }
        });
    }

    handleDownload(event) {
        window.open(event.target.dataset.id, "_blank");
    }
}