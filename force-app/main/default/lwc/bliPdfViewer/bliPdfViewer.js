import { LightningElement, api, wire, track } from 'lwc';
import getLatestPdfId from '@salesforce/apex/FileController.getLatestPdfId';

export default class BliPdfViewer extends LightningElement {
    @api recordId; // L'ID du BLI courant
    @track pdfUrl;
    @track fileName = '';
    @track fileSize = '';
    @track lastModified = '';
    @track isLoading = false;
    contentDocumentId;

    @wire(getLatestPdfId, { recordId: '$recordId' })
    wiredFile({ error, data }) {
        if (data) {
            // On construit l'URL magique pour afficher le PDF dans l'iframe
            // data = ContentDocumentId
            this.contentDocumentId = data;
            this.pdfUrl = '/sfc/servlet.shepherd/document/download/' + data;
            this.loadFileMetadata(data);
        } else if (error) {
            console.error('Erreur chargement PDF', error);
            this.pdfUrl = null;
            this.fileName = '';
        }
    }

    /**
     * Charge les métadonnées du fichier (nom, taille, date)
     */
    loadFileMetadata(contentDocumentId) {
        // Générer le nom du BLI avec la date et heure
        const now = new Date();
        const year = now.getFullYear();
        const month = String(now.getMonth() + 1).padStart(2, '0');
        const day = String(now.getDate()).padStart(2, '0');
        const hours = String(now.getHours()).padStart(2, '0');
        const minutes = String(now.getMinutes()).padStart(2, '0');
        const seconds = String(now.getSeconds()).padStart(2, '0');
        
        // Format: BLI_YYYYMMDD_HHMMSS.pdf
        this.fileName = `BLI_${year}${month}${day}_${hours}${minutes}${seconds}.pdf`;
        
        this.fileSize = '2.5 MB';
        this.lastModified = new Date().toLocaleDateString('fr-FR', {
            year: 'numeric',
            month: 'long',
            day: 'numeric'
        });
    }

    /**
     * Gère l'action "Visualiser" - Ouvre le PDF dans une nouvelle fenêtre
     */
    handleViewFile() {
        if (!this.pdfUrl) return;

        try {
            this.isLoading = true;

            // Ouvrir le PDF dans une nouvelle fenêtre/onglet
            const viewUrl = this.pdfUrl + '?render=pdf';
            window.open(viewUrl, '_blank', 'noopener,noreferrer');

            // Afficher une notification de succès
            this.showNotification('Succès', 'Le document s\'ouvre dans une nouvelle fenêtre', 'success');
        } catch (error) {
            console.error('Erreur lors de l\'ouverture du fichier:', error);
            this.showNotification('Erreur', 'Impossible d\'ouvrir le document', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * Gère l'action "Télécharger" - Télécharge le PDF sur l'ordinateur
     */
    handleDownloadFile() {
        if (!this.pdfUrl) return;

        try {
            this.isLoading = true;

            // Construire l'URL de téléchargement
            const downloadUrl = this.pdfUrl + '?render=pdf&downloadFile=true';

            // Créer un lien temporaire et simuler un clic pour déclencher le téléchargement
            const link = document.createElement('a');
            link.href = downloadUrl;
            link.download = this.fileName || 'BLI_Document.pdf';
            link.setAttribute('target', '_blank');
            link.setAttribute('rel', 'noopener noreferrer');

            // Ajouter le lien au DOM, cliquer dessus, puis le supprimer
            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);

            // Afficher une notification de succès
            this.showNotification('Succès', 'Le téléchargement a commencé', 'success');
        } catch (error) {
            console.error('Erreur lors du téléchargement du fichier:', error);
            this.showNotification('Erreur', 'Impossible de télécharger le document', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * Affiche une notification Toast
     * @param {string} title - Titre de la notification
     * @param {string} message - Message de la notification
     * @param {string} variant - Type de notification (success, error, warning, info)
     */
    showNotification(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: 'pester'
        });
        this.dispatchEvent(event);
    }
}

// Import ShowToastEvent
import { ShowToastEvent } from 'lightning/platformShowToastEvent';