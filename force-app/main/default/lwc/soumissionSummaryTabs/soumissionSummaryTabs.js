import { LightningElement, api, track } from 'lwc';
import getDossierAccess from '@salesforce/apex/SoumissionSummaryController.getDossierAccess';

export default class SoumissionSummaryTabs extends LightningElement {
    @api recordId;
    @track activeTab = 'messages';
    @track canViewTechnique = false;
    @track canViewFinancier = false;
    @track isLoading = true;

    // Tab configuration for maintainability
    baseTabConfig = [
        { id: 'messages', label: 'Conversation', icon: 'utility:chat', requiresAccess: null },
        { id: 'technique', label: 'Dossier technique', icon: 'utility:check', requiresAccess: 'technique' },
        { id: 'financier', label: 'Dossier financier', icon: 'utility:check', requiresAccess: 'financier' },
        { id: 'administratif', label: 'Dossier administratif', icon: 'utility:folder', requiresAccess: null },
        { id: 'autre', label: 'Autre', icon: 'utility:bundle', requiresAccess: null }
    ];

    renderedCallback() {
        if (this._lastLoadedId !== this.recordId && this.recordId) {
            this._lastLoadedId = this.recordId;
            this.loadAccess();
        }
    }

    async loadAccess() {
        try {
            const access = await getDossierAccess({ soumissionId: this.recordId });
            this.canViewTechnique = access && access.canViewTechnique === true;
            this.canViewFinancier = access && access.canViewFinancier === true;
            this.isLoading = false;
        } catch (e) {
            console.error('Error loading access:', e);
            this.canViewTechnique = false;
            this.canViewFinancier = false;
            this.isLoading = false;
        }
    }

    handleTabClick(event) {
        const tabId = event.currentTarget.dataset.tabId;
        
        // Check access control
        const tab = this.baseTabConfig.find(t => t.id === tabId);
        if (!tab) return;
        
        if (tab.requiresAccess === 'technique' && !this.canViewTechnique) {
            return;
        }
        if (tab.requiresAccess === 'financier' && !this.canViewFinancier) {
            return;
        }
        
        this.activeTab = tabId;
    }

    // Computed tabs with pre-computed class and icon for template
    get tabs() {
        return this.baseTabConfig.map(tab => ({
            ...tab,
            tabClass: this._computeTabClass(tab.id),
            tabIcon: this._computeTabIcon(tab.id)
        }));
    }

    _computeTabClass(tabId) {
        const isActive = this.activeTab === tabId;
        const tab = this.baseTabConfig.find(t => t.id === tabId);
        
        if (isActive) {
            return 'tab-btn active';
        }
        
        if (tab.requiresAccess === 'technique' && !this.canViewTechnique) {
            return 'tab-btn locked';
        }
        if (tab.requiresAccess === 'financier' && !this.canViewFinancier) {
            return 'tab-btn locked';
        }
        
        return 'tab-btn';
    }

    _computeTabIcon(tabId) {
        const tab = this.baseTabConfig.find(t => t.id === tabId);
        if (!tab) return '';
        
        if (tab.requiresAccess === 'technique') {
            return this.canViewTechnique ? 'utility:check' : 'utility:lock';
        }
        if (tab.requiresAccess === 'financier') {
            return this.canViewFinancier ? 'utility:check' : 'utility:lock';
        }
        
        return tab.icon;
    }

    // Tab content visibility getters
    get isMessagesTab() { return this.activeTab === 'messages'; }
    get isTechniqueTab() { return this.activeTab === 'technique'; }
    get isFinancierTab() { return this.activeTab === 'financier'; }
    get isAdministratifTab() { return this.activeTab === 'administratif'; }
    get isAutreTab() { return this.activeTab === 'autre'; }
}