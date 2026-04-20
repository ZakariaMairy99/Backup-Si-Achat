import { LightningElement, api, track } from 'lwc';
import getFilesForRecord from '@salesforce/apex/AO_FilePickerController.getFilesForRecord';
import getAvailableFileExtensions from '@salesforce/apex/AO_FilePickerController.getAvailableFileExtensions';
import getLabelsForRecord from '@salesforce/apex/AO_FilePickerController.getLabelsForRecord';
import uploadAndLinkContentVersion from '@salesforce/apex/AO_FilePickerController.uploadAndLinkContentVersion';

export default class AoRecordFiles extends LightningElement {
    @api recordId;
    @api objectApiName;
    @api showGenericUploader = false;

    @track files = [];
    @track uploadLabels = [];
    @track uploadSlots = [];
    @track acceptedFormats = [];
    @track loading = false;
    @track error;

    labelFileMap = {};

    /* =========================
       Lifecycle
    ==========================*/
    connectedCallback() {
        if (!this.recordId) return;
        this.init();
    }

    async init() {
        this.loading = true;
        try {
            await Promise.all([
                this.loadAcceptedFormats(),
                this.loadUploadLabels(),
                this.loadFiles()
            ]);
        } catch (e) {
            this.error = e;
        } finally {
            this.loading = false;
        }
    }

    /* =========================
       Data loading
    ==========================*/
    async loadAcceptedFormats() {
        const result = await getAvailableFileExtensions();
        this.acceptedFormats = (result || []).map(v => v.trim());
    }

    async loadUploadLabels() {
        const result = await getLabelsForRecord({
            recordId: this.recordId,
            objectApiName: this.objectApiName
        });
        this.uploadLabels = result || [];
    }

    async loadFiles() {
        const result = await getFilesForRecord({
            recordId: this.recordId,
            objectApiName: this.objectApiName,
            labels: null
        });

        this.files = result || [];
        this.buildMaps();
    }

    /* =========================
       Mapping logic
    ==========================*/
    buildMaps() {
        this.labelFileMap = {};

        for (const file of this.files) {
            if (file.filePrefix) {
                this.labelFileMap[file.filePrefix] = file;
            }
        }

        this.uploadSlots = this.uploadLabels.map(lbl => {
            return {
                label: lbl.label,
                developerName: lbl.developerName,
                file: this.labelFileMap[lbl.developerName] || null
            };
        });
    }

    /* =========================
       Upload
    ==========================*/
    handleFileChange(event) {
        const devName = event.target.dataset.devname;
        const file = event.target.files?.[0];
        if (!file || !devName) return;

        this.loading = true;
        this.error = null;

        const reader = new FileReader();
        reader.onload = async () => {
            try {
                const result = await uploadAndLinkContentVersion({
                    recordId: this.recordId,
                    developerName: devName,
                    fileName: file.name,
                    base64Data: reader.result,
                    contentType: file.type
                });

                const res = JSON.parse(result);
                if (!res.linked) {
                    throw new Error(res.message || 'File uploaded but not linked');
                }

                // allow Salesforce to index the document
                setTimeout(() => this.loadFiles(), 500);

            } catch (e) {
                this.error = e.message || e;
            } finally {
                this.loading = false;
            }
        };

        reader.readAsDataURL(file);
    }

    /* =========================
       Actions
    ==========================*/
    handleViewFile(event) {
        const devName = event.currentTarget.dataset.devname;
        const file = this.labelFileMap[devName];
        if (file?.downloadUrl) {
            window.open(file.downloadUrl, '_blank');
        }
    }

    handleUploadFinished() {
        this.loadFiles();
    }
}