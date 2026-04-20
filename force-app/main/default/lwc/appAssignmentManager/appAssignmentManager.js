import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getApps from '@salesforce/apex/AppAssignmentController.getApps';
import getProfiles from '@salesforce/apex/AppAssignmentController.getProfiles';
import getExistingProfileAssignments from '@salesforce/apex/AppAssignmentController.getExistingProfileAssignments';
import getProfileAssignmentCounts from '@salesforce/apex/AppAssignmentController.getProfileAssignmentCounts';
import deployAppConfig from '@salesforce/apex/AppAssignmentController.deployAppConfig';
import getAppBrandings from '@salesforce/apex/AppAssignmentController.getAppBrandings';
import saveAppBranding from '@salesforce/apex/AppAssignmentController.saveAppBranding';

export default class AppAssignmentManager extends LightningElement {
    @track appOptions = [];
    @track profileOptions = [];
    @track modalSelectedProfiles = [];
    @track searchTerm = '';
    @track brandings = [];
    @track brandingForm = {
        id: null,
        name: '',
        appIdentifier: '',
        primaryColor: '#0070D2',
        isEnabled: false
    };

    // Multi-step import flow
    @track showStep1 = true;
    @track showStep2 = false;
    @track showStep3 = false;
    @track step1Config = [];
    @track csvHeaders = '';
    @track targetFields = '';

    selectedAppId;
    selectedAppLabel = '';
    selectedAppLogo = '';
    activeSection = 'applications'; // 'applications' or 'costCenter' or 'colors'
    recordId = null;

    isLoading = false;
    isColorsLoading = false;
    isModalOpen = false;
    isModalLoading = false;
    escListenerAttached = false;
    
    isToggleModalOpen = false;
    toggleModalConfig = { brandingId: null, isEnabling: false };

    connectedCallback() {
        this.handleGlobalKeydown = this.handleGlobalKeydown.bind(this);
        this.loadBrandings();
        this.initializeStep1Config();
    }

    disconnectedCallback() {
        this.detachEscListener();
    }

    @wire(getApps)
    wiredApps({ data, error }) {
        if (data) {
            console.log('✓ getApps retrieved successfully:', data);
            this.appOptions = data.map(app => ({
                ...app,
                assignmentCountLabel: '0 profil'
            }));
            this.loadInitialCounts();
        } else if (error) {
            console.error('✗ getApps failed:', error);
            this.showToast('Erreur', 'Impossible de charger les applications.', 'error');
        }
    }

    @wire(getProfiles)
    wiredProfiles({ data, error }) {
        if (data) {
            console.log('✓ getProfiles retrieved successfully:', data);
            this.profileOptions = data;
        } else if (error) {
            console.error('✗ getProfiles failed:', error);
            this.showToast('Erreur', 'Impossible de charger les profils.', 'error');
        }
    }

    // Load profile counts per app for catalog badges.
    async loadInitialCounts() {
        const appIds = this.appOptions.map(app => app.value).filter(Boolean);
        if (!appIds.length) {
            console.log('ℹ loadInitialCounts: No app IDs to load');
            return;
        }

        try {
            console.log('⏳ getProfileAssignmentCounts loading...');
            const countsByApp = await getProfileAssignmentCounts({ appIds });
            console.log('✓ getProfileAssignmentCounts retrieved:', countsByApp);
            this.appOptions = this.appOptions.map(app => {
                const rawCount = countsByApp ? countsByApp[app.value] : 0;
                const count = Number.isFinite(rawCount) ? rawCount : parseInt(rawCount, 10) || 0;
                return {
                    ...app,
                    assignmentCountLabel: `${count} profil${count > 1 ? 's' : ''}`
                };
            });
        } catch (error) {
            console.error('✗ getProfileAssignmentCounts failed:', error);
            this.appOptions = this.appOptions.map(app => ({
                ...app,
                assignmentCountLabel: '0 profil'
            }));
        }
    }

    // Load color branding configurations
    loadBrandings() {
        this.isColorsLoading = true;
        getAppBrandings()
            .then(data => {
                this.brandings = data.map(item => ({
                    ...item,
                    isEnabled: item.isEnabled === 'true',
                    colorStyle: `background: ${item.primaryColor || '#0070D2'};`
                }));
            })
            .catch(error => {
                console.error('✗ getAppBrandings failed:', error);
                this.showToast('Erreur', 'Impossible de charger les configurations de couleur.', 'error');
            })
            .finally(() => {
                this.isColorsLoading = false;
            });
    }

    handleBrandingSelect(event) {
        const id = event.currentTarget.dataset.id;
        const branding = this.brandings.find(item => item.id === id);
        if (!branding) {
            return;
        }
        this.brandingForm = {
            id: branding.id,
            name: branding.name,
            appIdentifier: branding.appIdentifier,
            primaryColor: branding.primaryColor || '#0070D2',
            isEnabled: branding.isEnabled
        };
    }

    handleBrandingFieldChange(event) {
        const field = event.target.dataset.field;
        let value = event.target.type === 'checkbox' ? event.target.checked : event.target.value;
        this.brandingForm = {
            ...this.brandingForm,
            [field]: value
        };
    }

    handleNewBranding() {
        this.brandingForm = {
            id: null,
            name: '',
            appIdentifier: '',
            primaryColor: '#0070D2',
            isEnabled: false
        };
    }

    handleSaveBranding() {
        const payload = {
            brandingId: this.brandingForm.id,
            name: this.brandingForm.name,
            appIdentifier: this.brandingForm.appIdentifier,
            primaryColor: this.brandingForm.primaryColor,
            isEnabled: this.brandingForm.isEnabled
        };

        saveAppBranding(payload)
            .then(() => {
                this.showToast('Succès', 'Configuration des couleurs enregistrée.', 'success');
                this.loadBrandings();
                this.handleNewBranding();
            })
            .catch(error => {
                console.error('✗ saveAppBranding failed:', error);
                this.showToast('Erreur', 'Impossible d’enregistrer la configuration des couleurs.', 'error');
            });
    }
    handleToggleBrandingActive(event) {
        event.stopPropagation();
        const id = event.currentTarget.dataset.id;
        const branding = this.brandings.find(item => item.id === id);
        if (!branding) {
            return;
        }
        this.toggleModalConfig = { 
            brandingId: branding.id, 
            isEnabling: !branding.isEnabled 
        };
        this.isToggleModalOpen = true;
    }

    handleOpenToggleModal(event) {
        event.stopPropagation();
        const button = event.currentTarget;
        const id = button.dataset.id;
        const branding = this.brandings.find(item => item.id === id);
        
        if (!branding) {
            return;
        }

        this.toggleModalConfig = {
            brandingId: branding.id,
            isEnabling: !branding.isEnabled
        };
        this.isToggleModalOpen = true;
    }

    handleCloseToggleModal() {
        this.isToggleModalOpen = false;
        this.toggleModalConfig = { brandingId: null, isEnabling: false };
    }

    handleConfirmToggle() {
        const { brandingId, isEnabling } = this.toggleModalConfig;
        const branding = this.brandings.find(item => item.id === brandingId);
        
        if (!branding) {
            this.handleCloseToggleModal();
            return;
        }

        const payload = {
            brandingId: branding.id,
            name: branding.name,
            appIdentifier: branding.appIdentifier,
            primaryColor: branding.primaryColor || '#0070D2',
            isEnabled: isEnabling
        };

        saveAppBranding(payload)
            .then(() => {
                const status = isEnabling ? 'activée' : 'désactivée';
                this.showToast('Succès', `Configuration ${status}.`, 'success');
                this.handleCloseToggleModal();
                this.loadBrandings();
            })
            .catch(error => {
                console.error('✗ Toggle branding failed:', error);
                this.showToast('Erreur', 'Impossible de modifier la configuration.', 'error');
            });
    }
    // Filter Logic
    handleSearch(event) {
        this.searchTerm = event.target.value.toLowerCase();
    }

    get filteredApps() {
        return this.appOptions
            .filter(app => app.label.toLowerCase().includes(this.searchTerm))
            .map(app => ({
                ...app,
                description: app.description || 'Aucune description disponible pour cette application.'
            }));
    }

    get hasApps() { return this.filteredApps.length > 0; }
    get isApplicationsSection() { return this.activeSection === 'applications'; }
    get isColorsSection() { return this.activeSection === 'colors'; }
    get isCostCenterSection() { return this.activeSection === 'costCenter'; }
    get applicationsNavClass() { return this.activeSection === 'applications' ? 'nav-item activeSection' : 'nav-item'; }
    get colorsNavClass() { return this.activeSection === 'colors' ? 'nav-item activeSection' : 'nav-item'; }
    get costCenterNavClass() { return this.activeSection === 'costCenter' ? 'nav-item activeSection' : 'nav-item'; }

    get brandingItems() {
        return this.brandings.map(item => ({
            ...item,
            className: item.id === this.brandingForm.id ? 'branding-item active' : 'branding-item',
            enabledLabel: item.isEnabled ? 'Actif' : 'Inactif'
        }));
    }

    get appIdentifierOptions() {
        return this.appOptions.map(app => ({
            label: app.label,
            value: app.label
        }));
    }

    get brandingCardTitle() {
        return this.brandingForm.id ? 'Modifier la configuration' : 'Nouvelle configuration';
    }

    get selectedProfileLabels() {
        if (!this.modalSelectedProfiles?.length || !this.profileOptions?.length) {
            return [];
        }

        const profileLabelById = new Map(this.profileOptions.map(p => [p.value, p.label]));
        return this.modalSelectedProfiles.map(id => profileLabelById.get(id) || id);
    }

    // Multi-step flow initialization
    initializeStep1Config() {
        this.step1Config = [
            {
                key: 'entity',
                label: 'Entité',
                displayIndex: 1,
                sObject: 'Account',
                labelField: 'Name'
            },
            {
                key: 'department',
                label: 'Département',
                displayIndex: 2,
                sObject: 'Department__c',
                labelField: 'Name'
            },
            {
                key: 'costCenter',
                label: 'Centre de Coût',
                displayIndex: 3,
                sObject: 'CostCenter__c',
                labelField: 'Name'
            },
            {
                key: 'purchaseFamily',
                label: 'Code Famille Achat',
                displayIndex: 4,
                sObject: 'PurchaseFamily__c',
                labelField: 'Code__c'
            }
        ];
    }

    handleStep1Complete(event) {
        console.log('Step 1 completed:', event.detail);
        // Move to step 2
        this.showStep1 = false;
        this.showStep2 = true;
        this.showStep3 = false;
        this.showToast('Succès', 'Configuration analytique complétée.', 'success');
    }

    handleStep2Complete(event) {
        console.log('Step 2 completed:', event.detail);
        this.csvHeaders = event.detail.csvHeaders || '';
        // Move to step 3
        this.showStep1 = false;
        this.showStep2 = false;
        this.showStep3 = true;
        this.showToast('Succès', 'Fichier chargé avec succès.', 'success');
    }

    handleStep3Complete(event) {
        console.log('Step 3 completed:', event.detail);
        // Flow complete - reset to step 1
        this.showStep1 = true;
        this.showStep2 = false;
        this.showStep3 = false;
        this.csvHeaders = '';
        this.targetFields = '';
        this.showToast('Succès', 'Import complété avec succès!', 'success');
    }

    // Navigation
    handleNavClick(event) {
        const section = event.currentTarget.dataset.section;
        this.activeSection = section;
        console.log('Navigation switched to:', section);
        if (section === 'colors') {
            this.loadBrandings();
        }
    }

    // Modal Opening
    handleOpenModalAppSelection(event) {
        const appId = event.currentTarget.dataset.id;
        const app = this.appOptions.find(a => a.value === appId);
        if (!app) {
            console.warn('App selection failed: app not found for id', appId);
            return;
        }

        this.selectedAppId = appId;
        this.selectedAppLabel = app.label;
        this.selectedAppLogo = app.logo || '';
        this.isModalOpen = true;
        this.isModalLoading = true;
        this.attachEscListener();

        getExistingProfileAssignments({ appId })
            .then(data => {
                this.modalSelectedProfiles = data || [];
            })
            .catch(error => {
                console.error('✗ getExistingProfileAssignments failed:', error);
                const message = error?.body?.message || error?.message || 'Impossible de charger les profils existants.';
                this.showToast('Erreur', message, 'error');
            })
            .finally(() => {
                this.isModalLoading = false;
            });
    }

    handleCloseModal() {
        this.isModalOpen = false;
        this.modalSelectedProfiles = [];
        this.selectedAppId = '';
        this.selectedAppLabel = '';
        this.selectedAppLogo = '';
        this.detachEscListener();
    }

    handleGlobalKeydown(event) {
        if (event.key === 'Escape' && this.isModalOpen) {
            event.preventDefault();
            this.handleCloseModal();
        }
    }

    attachEscListener() {
        if (this.escListenerAttached) {
            return;
        }
        window.addEventListener('keydown', this.handleGlobalKeydown);
        this.escListenerAttached = true;
    }

    detachEscListener() {
        if (!this.escListenerAttached) {
            return;
        }
        window.removeEventListener('keydown', this.handleGlobalKeydown);
        this.escListenerAttached = false;
    }

    handleModalProfileChange(event) {
        this.modalSelectedProfiles = event.detail.value;
    }

    handleSaveProfileAssignments() {
        if (!this.selectedAppId) {
            this.showToast('Erreur', 'Aucune application sélectionnée.', 'error');
            return;
        }

        this.isModalLoading = true;
        deployAppConfig({ appId: this.selectedAppId, profileIds: this.modalSelectedProfiles })
            .then(() => {
                this.showToast('Succès', 'Accès aux profils mis à jour.', 'success');
                this.loadInitialCounts();
                this.handleCloseModal();
            })
            .catch(error => {
                console.error('✗ deployAppConfig failed:', error);
                const message = error?.body?.message || error?.message || 'Impossible de mettre à jour les accès.';
                this.showToast('Erreur', message, 'error');
            })
            .finally(() => {
                this.isModalLoading = false;
            });
    }

    handleCostCenterFlowStatusChange(event) {
        const flowStatus = event.detail.status;
        console.log('Cost Center Flow Status:', flowStatus);
        
        if (flowStatus === 'FINISHED' || flowStatus === 'FINISHED_SCREEN') {
            console.log('Cost Center flow completed successfully');
            this.showToast('Succès', 'Import centre de coûts complété avec succès.', 'success');
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}