import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi';
import Id from '@salesforce/user/Id';
import NAME_FIELD from '@salesforce/schema/User.Name';
import PHOTO_FIELD from '@salesforce/schema/User.SmallPhotoUrl';
import LABELLE_LOGO from '@salesforce/resourceUrl/laBelle';

export default class PortalHeader extends NavigationMixin(LightningElement) {
    logoUrl = LABELLE_LOGO;
    userId = Id;
    userName;
    userPhoto;

    @track isMenuOpen = false;
    @track isAvisAOOpen = false;
    @track isConsultationsRFQOpen = false;
    @track isConsultationsOpen = false;
    @track isEspaceFournisseurOpen = false;
    @track isMobileMenuOpen = false;

    // Timers pour mouseleave dengan delay
    closeConsultationsTimer;
    closeEspaceFournisseurTimer;

    // ── User data ─────────────────────────────
    @wire(getRecord, { recordId: '$userId', fields: [NAME_FIELD, PHOTO_FIELD] })
    wiredUser({ error, data }) {
        if (data) {
            this.userName = data.fields.Name.value;
            this.userPhoto = data.fields.SmallPhotoUrl.value;
        } else if (error) {
            console.error('Error fetching user data', error);
            this.userName = 'Invité';
        }
    }

    get userInitials() {
        if (!this.userName) return 'U';
        return this.userName
            .split(' ')
            .map(n => n[0])
            .join('')
            .toUpperCase()
            .slice(0, 2);
    }

    get hasPhoto() {
        return !!this.userPhoto;
    }

    // ── Dropdown : Consultations ───────────────
    openConsultations() {
        if (window.innerWidth > 992) {
            clearTimeout(this.closeConsultationsTimer);
            this.isConsultationsOpen = true;
        }
    }

    closeConsultations() {
        if (window.innerWidth > 992) {
            this.closeConsultationsTimer = setTimeout(() => {
                this.isConsultationsOpen = false;
            }, 200);
        }
    }

    // ── Dropdown : Espace Fournisseur ──────────
    openEspaceFournisseur() {
        if (window.innerWidth > 992) {
            clearTimeout(this.closeEspaceFournisseurTimer);
            this.isEspaceFournisseurOpen = true;
        }
    }

    closeEspaceFournisseur() {
        if (window.innerWidth > 992) {
            this.closeEspaceFournisseurTimer = setTimeout(() => {
                this.isEspaceFournisseurOpen = false;
            }, 200);
        }
    }

    toggleConsultationsMenu(event) {
        event.preventDefault();
        event.stopPropagation();
        clearTimeout(this.closeConsultationsTimer);
        this.isConsultationsOpen = !this.isConsultationsOpen;
        if (this.isConsultationsOpen) {
            this.isEspaceFournisseurOpen = false;
            clearTimeout(this.closeEspaceFournisseurTimer);
        }
    }

    toggleEspaceFournisseurMenu(event) {
        event.preventDefault();
        event.stopPropagation();
        clearTimeout(this.closeEspaceFournisseurTimer);
        this.isEspaceFournisseurOpen = !this.isEspaceFournisseurOpen;
        if (this.isEspaceFournisseurOpen) {
            this.isConsultationsOpen = false;
            this.isAvisAOOpen = false;
            clearTimeout(this.closeConsultationsTimer);
        }
    }

    // ── Submenu : Avis AO ──────────────────────
    toggleSubMenu(event) {
        event.stopPropagation();
        const parentKey = event.currentTarget.dataset.parent;
        if (parentKey === 'avis-ao') {
            this.isAvisAOOpen = !this.isAvisAOOpen;
            if (this.isAvisAOOpen) {
                this.isConsultationsRFQOpen = false;
            }
        } else if (parentKey === 'consultations-rfq') {
            this.isConsultationsRFQOpen = !this.isConsultationsRFQOpen;
            if (this.isConsultationsRFQOpen) {
                this.isAvisAOOpen = false;
            }
        }
    }

    // ── User menu ──────────────────────────────
    toggleUserMenu(event) {
        event.stopPropagation();
        this.isMenuOpen = !this.isMenuOpen;
    }

    toggleMobileMenu(event) {
        event.stopPropagation();
        this.isMobileMenuOpen = !this.isMobileMenuOpen;
        if (!this.isMobileMenuOpen) {
            this.isConsultationsOpen = false;
            this.isEspaceFournisseurOpen = false;
            this.isAvisAOOpen = false;
            this.isConsultationsRFQOpen = false;
        }
    }

    get navContainerClass() {
        return `nav-container${this.isMobileMenuOpen ? ' open' : ''}`;
    }

    // Event utility pour arrêter la propagation
    stopPropagation(event) {
        event.stopPropagation();
    }

    // Ferme le menu user si clic hors du composant
    connectedCallback() {
        this._handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this._handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this._handleOutsideClick);
    }

    handleOutsideClick() {
        if (this.isMenuOpen) {
            this.isMenuOpen = false;
        }
        clearTimeout(this.closeConsultationsTimer);
        clearTimeout(this.closeEspaceFournisseurTimer);
        this.isConsultationsOpen = false;
        this.isEspaceFournisseurOpen = false;
        this.isAvisAOOpen = false;
        this.isConsultationsRFQOpen = false;
        this.isMobileMenuOpen = false;
    }

    // ── Navigation ────────────────────────────
    handleDropdownClick(event) {
        event.preventDefault();
        event.stopPropagation();
        const targetName = event.currentTarget.dataset.name;
        // Fermer tous les dropdowns après clic
        clearTimeout(this.closeConsultationsTimer);
        clearTimeout(this.closeEspaceFournisseurTimer);
        this.isConsultationsOpen = false;
        this.isEspaceFournisseurOpen = false;
        this.isAvisAOOpen = false;
        this.isConsultationsRFQOpen = false;
        this.isMobileMenuOpen = false;
        this.navigateToPage(targetName);
    }

    handleNavigate(event) {
        event.preventDefault();
        event.stopPropagation();
        const targetName = event.currentTarget.dataset.name;
        this.isMobileMenuOpen = false;
        this.navigateToPage(targetName);
    }

    navigateToPage(targetName) {
        console.log('Navigating to:', targetName);
        let pageReference;

        switch (targetName) {
            case 'Accueil':
                pageReference = {
                    type: 'standard__webPage',
                    attributes: { url: '/' }
                };
                break;
            case 'Avis_AO__c':
                pageReference = {
                    type: 'standard__objectPage',
                    attributes: {
                        objectApiName: 'Appel_Offres__c',
                        actionName: 'list'
                    }
                };
                break;
            case 'AO_Restreints__c':
                pageReference = {
                    type: 'comm__namedPage',
                    attributes: { name: 'AO_Restreints__c' }
                };
                break;
            case 'RFQ_Consultations__c':
                pageReference = {
                    type: 'comm__namedPage',
                    attributes: { name: 'Mes_Consultations_restreintes__c' }
                };
                break;
            case 'Mes_Soumissions__c':
                pageReference = {
                    type: 'standard__objectPage',
                    attributes: {
                        objectApiName: 'Soumission__c',
                        actionName: 'list'
                    }
                };
                break;
            case 'Mes_Discussions__c':
                pageReference = {
                    type: 'comm__namedPage',
                    attributes: { name: 'Mes_Discussions__c' }
                };
                break;
            case 'Mes_Bons_De_Commande':
                pageReference = {
                    type: 'comm__namedPage',
                    attributes: { name: 'Mes_Bons_de_Commande__c' }
                };
                break;
            case 'Mes_Factures':
                pageReference = {
                    type: 'comm__namedPage',
                    attributes: { name: 'Mes_Factures__c' }
                };
                break;
            case 'Mes_Contrats__c':
                pageReference = {
                    type: 'standard__webPage',
                    attributes: { url: '/mes-contrats' }
                };
                break;
            default:
                console.error('No matching case for:', targetName);
                break;
        }

        if (pageReference) {
            this[NavigationMixin.Navigate](pageReference);
        }
    }

    handleProfileNavigate() {
        this.isMenuOpen = false;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: { name: 'profile__c' }
        });
    }

    handleLogout() {
        window.location.href = '/portal/secur/logout.jsp';
    }
}