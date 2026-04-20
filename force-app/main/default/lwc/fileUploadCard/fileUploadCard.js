// Composant LWC pour l'affichage custom d'un fichier uploadé (nom, icône, état, actions)
import { LightningElement, api } from 'lwc';

export default class FileUploadCard extends LightningElement {
    @api fileName = '';
    @api fileType = 'pdf'; // pdf, xls, csv, etc.
    @api status = 'success'; // success, loading, failed
    @api message = '';

    get iconName() {
        if (this.fileType.includes('pdf')) return 'doctype:pdf';
        if (this.fileType.includes('xls')) return 'doctype:excel';
        if (this.fileType.includes('csv')) return 'doctype:csv';
        return 'doctype:attachment';
    }

    get statusClass() {
        if (this.status === 'success') return 'file-status-success';
        if (this.status === 'loading') return 'file-status-loading';
        return 'file-status-failed';
    }

    handleRemove() {
        this.dispatchEvent(new CustomEvent('remove'));
    }

    handleRetry() {
        this.dispatchEvent(new CustomEvent('retry'));
    }
}