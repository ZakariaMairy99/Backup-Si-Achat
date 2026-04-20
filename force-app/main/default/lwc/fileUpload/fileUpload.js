import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { FlowAttributeChangeEvent } from 'lightning/flowSupport';
import MODELE from '@salesforce/resourceUrl/modele_import_budget';

export default class UploadBudgetLWC extends LightningElement {
    
    @api recordId; 
    // Allows Flow to pass an uploaded ContentVersion Id for the template
    @api templateContentVersionId;
    @api Content_Versions_Id;
    @api Content_Versions_Id_Collection = [];
    @api Content_Document_Ids = [];
    
    @track fileName;

    handleUploadFinished(event) {
        // Récupère les fichiers uploadés
        const uploadedFiles = event.detail.files;
        
        
        if (uploadedFiles && uploadedFiles.length > 0) {
            // Récupère le ContentVersionId et ContentDocumentId du premier fichier
            const contentVersionId = uploadedFiles[0].contentVersionId;
            const contentDocumentId = uploadedFiles[0].documentId;
            this.fileName = uploadedFiles[0].name;
            
            
            // Met à jour les variables pour le Flow
            this.Content_Versions_Id = contentVersionId; // String pour compatibilité
            this.Content_Versions_Id_Collection = [contentVersionId]; // Array pour le Loop
            this.Content_Document_Ids = [contentDocumentId];
            
            console.log('Variables set - Content_Versions_Id:', this.Content_Versions_Id);
            console.log('Variables set - Content_Versions_Id_Collection:', this.Content_Versions_Id_Collection);
            console.log('Variables set - Content_Document_Ids:', this.Content_Document_Ids);
            
            // Dispatch les événements pour le Flow
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id', contentVersionId));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Versions_Id_Collection', [contentVersionId]));
            this.dispatchEvent(new FlowAttributeChangeEvent('Content_Document_Ids', [contentDocumentId]));
            

            this.dispatchEvent(new ShowToastEvent({
                title: 'Succès',
                message: 'Fichier chargé avec succès : ' + uploadedFiles[0].name,
                variant: 'success'
            }));
            
        } else {
            console.error('No files uploaded or uploadedFiles is empty');
        }
    }

    handleDownloadTemplate() {
        // kept for backward compatibility; open the resolved template URL
        try {
            window.open(this.templateUrl, '_blank');
            this.dispatchEvent(new ShowToastEvent({
                title: 'Téléchargement',
                message: 'Le modèle CSV s\'ouvre dans un nouvel onglet.',
                variant: 'info'
            }));
        } catch (e) {
            console.error('Error opening template URL:', e);
            this.dispatchEvent(new ShowToastEvent({
                title: 'Erreur',
                message: 'Impossible d\'ouvrir le modèle. Essayez en dehors du concepteur de Flow.',
                variant: 'error'
            }));
        }
    }

    // Returns the download URL: use passed ContentVersion Id if available, otherwise static resource
    get templateUrl() {
        if (this.templateContentVersionId) {
            return '/sfc/servlet.shepherd/version/download/' + this.templateContentVersionId;
        }
        return MODELE;
    }
}