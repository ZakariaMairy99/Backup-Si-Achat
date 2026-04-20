import { LightningElement, api } from 'lwc';

export default class AccountFileListReplica extends LightningElement {
    @api recordId;

    // List of documents matching your requirements
    requiredDocs = [
        { id: '1', label: "Document contractuel signé" },
        { id: '2', label: "Attestation d'assurance (RC)" },
        { id: '3', label: "Attestation RIB" },
        { id: '4', label: "ICE" }
    ];

    handleUploadFinished(event) {
        // Logic when a file is successfully uploaded
        const docId = event.target.dataset.id;
        console.log('File uploaded for:', docId);
        // You might want to refresh the list or show a toast message here
    }

    handleRemove(event) {
        const docId = event.currentTarget.dataset.id;
        console.log('Remove clicked for:', docId);
        // Add logic to delete the file
    }
}