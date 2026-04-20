import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Données statiques simulant l'output du Flow (Métadonnées Standards)
const MOCK_STANDARDS = [
    { MasterLabel: 'Registre de Commerce (RC)', Type_de_Document__c: 'Administratif', Order__c: 1, DeveloperName: 'RC_001' },
    { MasterLabel: 'Attestation Fiscale', Type_de_Document__c: 'Administratif', Order__c: 2, DeveloperName: 'AF_002' },
    { MasterLabel: 'Mémoire Technique détaillée', Type_de_Document__c: 'Technique', Order__c: 1, DeveloperName: 'MT_001' },
    { MasterLabel: 'Bordereau des prix (Modèle Excel)', Type_de_Document__c: 'Financier', Order__c: 1, DeveloperName: 'BP_001' }
];
export default class Documents_AO extends LightningElement {
     @api recordId;
    @track allSections = []; // Liste principale des dossiers
    @track tempLines = [];   // Lignes temporaires pour la création
    @track searchTerm = '';
    @track currentPage = 1;
    pageSize = 8;
    
    // États des Modals
    @track isCreateModalOpen = false;
    @track isEditModalOpen = false;

    connectedCallback() {
        this.initData(MOCK_STANDARDS);
    }

    // Pagination & Filtrage
    get filteredSections() {
        if (!this.searchTerm) return this.allSections;
        return this.allSections.filter(section => 
            section.name.toLowerCase().includes(this.searchTerm.toLowerCase())
        );
    }

    get pagedSections() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = this.currentPage * this.pageSize;
        return this.filteredSections.slice(start, end);
    }

    get totalPages() {
        return Math.ceil(this.filteredSections.length / this.pageSize) || 1;
    }

    get isFirstPage() {
        return this.currentPage === 1;
    }

    get isLastPage() {
        return this.currentPage >= this.totalPages;
    }

    handlePreviousPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
        }
    }

    handleNextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
        }
    }

    get hasResults() {
        return this.filteredSections.length > 0;
    }

    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.currentPage = 1;
    }

    // Initialisation : Regroupe les standards par type de dossier
    initData(data) {
        const sectionsMap = {};
        data.forEach(item => {
            const type = item.Type_de_Document__c || 'Autre';
            if (!sectionsMap[type]) {
                sectionsMap[type] = { name: type, lines: [] };
            }
            sectionsMap[type].lines.push({
                id: item.DeveloperName,
                parametre: item.MasterLabel,
                description: '',
                ordre: item.Order__c,
                isStandard: true
            });
        });
        this.allSections = Object.values(sectionsMap);
    }

    // --- LOGIQUE MODAL CRÉATION ---

    handleOpenCreateModal() {
        this.tempFolderName = '';
        this.tempLines = [{ id: Date.now(), parametre: '', description: '', isStandard: false }];
        this.isCreateModalOpen = true;
    }

    handleCloseCreateModal() {
        this.isCreateModalOpen = false;
    }

    handleNameChange(event) {
        this.tempFolderName = event.target.value;
    }

    handleAddLineInCreate() {
        this.tempLines = [...this.tempLines, { id: Date.now(), parametre: '', description: '', isStandard: false }];
    }

    handleTempParamChange(event) {
        const id = event.target.dataset.id;
        this.tempLines.find(l => l.id == id).parametre = event.target.value;
    }

    handleTempDescChange(event) {
        const id = event.target.dataset.id;
        this.tempLines.find(l => l.id == id).description = event.target.value;
    }

    handleConfirmCreateFolder() {
        if (!this.tempFolderName) {
            this.showToast('Erreur', 'Le nom du dossier est obligatoire', 'error');
            return;
        }

        const newFolder = {
            name: this.tempFolderName,
            lines: [...this.tempLines]
        };

        // Ajout à la grille
        this.allSections = [...this.allSections, newFolder];
        this.isCreateModalOpen = false;
        
        // Sauvegarde globale suite à création
        this.handleSaveAll();
    }

    handleDeleteTempLine(event) {
        const id = event.target.dataset.id;
        this.tempLines = this.tempLines.filter(l => l.id != id);
    }

    handleDeleteFolder(event) {
        event.stopPropagation();
        const sectionName = event.currentTarget.dataset.section;
        this.allSections = this.allSections.filter(s => s.name !== sectionName);
        this.showToast('Supprimé', `Le dossier "${sectionName}" a été supprimé`, 'info');
    }

    // --- LOGIQUE MODAL ÉDITION ---

    handleOpenEditModal(event) {
        const sectionName = event.currentTarget.dataset.section;
        this.selectedSection = this.allSections.find(s => s.name === sectionName);
        this.isEditModalOpen = true;
    }

    handleCloseEditModal() {
        this.isEditModalOpen = false;
    }

    handleSaveEdit() {
        // Logique de sauvegarde globale
        this.handleSaveAll();
        this.isEditModalOpen = false;
    }

    handleAddLineInEdit() {
        this.selectedSection.lines.push({
            id: 'custom_' + Date.now(),
            parametre: '',
            description: '',
            isStandard: false
        });
        this.allSections = [...this.allSections];
    }

    handleEditInputChange(event) {
        const { id, field } = event.target.dataset;
        const line = this.selectedSection.lines.find(l => l.id == id);
        line[field] = event.target.value;
    }

    handleFileChange(event) {
        const id = event.target.dataset.id;
        const file = event.target.files[0];
        if (file) {
            this.showToast('Fichier chargé', `${file.name} sélectionné`, 'success');
            // Logique supplémentaire pour stocker le fichier si nécessaire
        }
    }

    handleDeleteLine(event) {
        const id = event.target.dataset.id;
        this.selectedSection.lines = this.selectedSection.lines.filter(l => l.id != id);
        this.allSections = [...this.allSections];
    }

    // --- SAUVEGARDE FINALE ---

    handleSaveAll() {
        // Simulation de préparation du JSON pour Apex
        const finalData = [];
        this.allSections.forEach(sec => {
            sec.lines.forEach((line, idx) => {
                finalData.push({
                    dossier: sec.name,
                    param: line.parametre,
                    desc: line.description,
                    isStandard: line.isStandard,
                    ordre: idx + 1
                });
            });
        });

        console.log('JSON FINAL :', JSON.stringify(finalData));
        this.showToast('Sauvegarde', 'JSON prêt pour Apex (voir console)', 'info');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}