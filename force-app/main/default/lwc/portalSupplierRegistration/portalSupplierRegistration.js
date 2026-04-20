import { LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import submitRegistration from '@salesforce/apex/PortalRegistrationController.submitRegistration';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import LOGO_LABELLE from '@salesforce/resourceUrl/laBelle';

export default class PortalSupplierRegistration extends NavigationMixin(LightningElement) {
    logoLabelle = LOGO_LABELLE;
    @track currentStep = 1;
    @track accountId; // Will be populated after record creation
    @track selectedMetricsYear = 2026; // Default year for metrics
    @track errorMessage = ''; // Global error message for the form
    @track isLoading = false; // Controls the loading spinner
    @track loadingText = 'Chargement en cours...'; // Default loading text
    @track registrationData = {
        raisonSociale: '',
        nomCommercial: '',
        formeJuridique: '',
        formeJuridiqueAutre: '',
        country: 'MA',
        ice: '',
        rc: '',
        identifiantFiscal: '',
        siret: '',
        tva: '',
        identifiantFiscal1: '',
        identifiantFiscal2: '',
        address: '',
        postalCode: '',
        city: '',
        phone: '',
        website: '',
        emailEntreprise: '',
        civility: '',
        contactNom: '',
        contactPrenom: '',
        contactMobile: '',
        otherPhone: '',
        contactEmail: '',
        language: 'FR',
        timezone: 'Africa/Casablanca',
        dateCreation: '',
        typeEntreprise: '',
        categorieFournisseur: '',
        effectifTotal2024: 0,
        effectifTotal2025: 0,
        effectifTotal2026: 0,
        effectifEncadrement2024: 0,
        effectifEncadrement2025: 0,
        effectifEncadrement2026: 0,
        certifications: [],
        certificationsAutre: '',
        hsePolicy: false
    };

    get hseOptions() {
        return [
            { label: 'Oui', value: 'true' },
            { label: 'Non', value: 'false' }
        ];
    }

    // Options
    get certificationOptions() {
        return [
            { label: 'ISO 9001', value: 'ISO 9001' },
            { label: 'ISO 14001', value: 'ISO 14001' },
            { label: 'OHSAS 18001', value: 'OHSAS 18001' },
            { label: 'ISO 45001', value: 'ISO 45001' },
            { label: 'ISO 27001', value: 'ISO 27001' },
            { label: 'HACCP', value: 'HACCP' },
            { label: 'CMMI', value: 'CMMI' },
            { label: 'ISO 50001', value: 'ISO 50001' },
            { label: 'IATF 16949', value: 'IATF 16949' },
            { label: 'ISO 20000-1', value: 'ISO 20000-1' },
            { label: 'ISO 26000', value: 'ISO 26000' }
        ];
    }

    get countryOptions() {
        return [
            { label: 'Maroc', value: 'MA' },
            { label: 'France', value: 'FR' },
            { label: 'Afghanistan', value: 'AF' },
            { label: 'Afrique du Sud', value: 'ZA' },
            { label: 'Åland, Îles', value: 'AX' },
            { label: 'Albanie', value: 'AL' },
            { label: 'Algérie', value: 'DZ' },
            { label: 'Allemagne', value: 'DE' },
            { label: 'Andorre', value: 'AD' },
            { label: 'Angola', value: 'AO' },
            { label: 'Anguilla', value: 'AI' },
            { label: 'Antarctique', value: 'AQ' },
            { label: 'Antigua et Barbuda', value: 'AG' },
            { label: 'Arabie Saoudite', value: 'SA' },
            { label: 'Argentine', value: 'AR' },
            { label: 'Arménie', value: 'AM' },
            { label: 'Aruba', value: 'AW' },
            { label: 'Australie', value: 'AU' },
            { label: 'Autriche', value: 'AT' },
            { label: 'Azerbaïdjan', value: 'AZ' },
            { label: 'Bahamas', value: 'BS' },
            { label: 'Bahrein', value: 'BH' },
            { label: 'Bangladesh', value: 'BD' },
            { label: 'Barbade', value: 'BB' },
            { label: 'Bélarus', value: 'BY' },
            { label: 'Belgique', value: 'BE' },
            { label: 'Bélize', value: 'BZ' },
            { label: 'Bénin', value: 'BJ' },
            { label: 'Bermudes', value: 'BM' },
            { label: 'Bhoutan', value: 'BT' },
            { label: 'Bolivie (État plurinational de)', value: 'BO' },
            { label: 'Bosnie-Herzégovine', value: 'BA' },
            { label: 'Botswana', value: 'BW' },
            { label: 'Brésil', value: 'BR' },
            { label: 'Bulgarie', value: 'BG' },
            { label: 'Burkina Faso', value: 'BF' },
            { label: 'Burundi', value: 'BI' },
            { label: 'Cabo Verde', value: 'CV' },
            { label: 'Cameroun', value: 'CM' },
            { label: 'Canada', value: 'CA' },
            { label: 'Chili', value: 'CL' },
            { label: 'Chine', value: 'CN' },
            { label: 'Chypre', value: 'CY' },
            { label: 'Colombie', value: 'CO' },
            { label: 'Comores', value: 'KM' },
            { label: 'Congo', value: 'CG' },
            { label: 'Congo, République démocratique du', value: 'CD' },
            { label: 'Corée, République de', value: 'KR' },
            { label: 'Corée, République populaire démocratique de', value: 'KP' },
            { label: 'Costa Rica', value: 'CR' },
            { label: 'Côte d\'Ivoire', value: 'CI' },
            { label: 'Croatie', value: 'HR' },
            { label: 'Cuba', value: 'CU' },
            { label: 'Curaçao', value: 'CW' },
            { label: 'Danemark', value: 'DK' },
            { label: 'Djibouti', value: 'DJ' },
            { label: 'Dominicaine, République', value: 'DO' },
            { label: 'Egypte', value: 'EG' },
            { label: 'El Salvador', value: 'SV' },
            { label: 'Emirats arabes unis', value: 'AE' },
            { label: 'Equateur', value: 'EC' },
            { label: 'Erythrée', value: 'ER' },
            { label: 'Espagne', value: 'ES' },
            { label: 'Estonie', value: 'EE' },
            { label: 'Etats-Unis d\'Amérique', value: 'US' },
            { label: 'Ethiopie', value: 'ET' },
            { label: 'Falkland/Malouines (Îles)', value: 'FK' },
            { label: 'Finlande', value: 'FI' },
            { label: 'Gabon', value: 'GA' },
            { label: 'Gambie', value: 'GM' },
            { label: 'Géorgie', value: 'GE' },
            { label: 'Ghana', value: 'GH' },
            { label: 'Gibraltar', value: 'GI' },
            { label: 'Grèce', value: 'GR' },
            { label: 'Grenade', value: 'GD' },
            { label: 'Groenland', value: 'GL' },
            { label: 'Guadeloupe', value: 'GP' },
            { label: 'Guam', value: 'GU' },
            { label: 'Guatemala', value: 'GT' },
            { label: 'Guinée', value: 'GN' },
            { label: 'Guinée-Bissau', value: 'GW' },
            { label: 'Guinée équatoriale', value: 'GQ' },
            { label: 'Guyana', value: 'GY' },
            { label: 'Guyane française', value: 'GF' },
            { label: 'Haïti', value: 'HT' },
            { label: 'Honduras', value: 'HN' },
            { label: 'Hong Kong', value: 'HK' },
            { label: 'Hongrie', value: 'HU' },
            { label: 'Île de Man', value: 'IM' },
            { label: 'Îles vierges britanniques', value: 'VG' },
            { label: 'Îles vierges des Etats-Unis', value: 'VI' },
            { label: 'Inde', value: 'IN' },
            { label: 'Indonésie', value: 'ID' },
            { label: 'Iran, République islamique d\'', value: 'IR' },
            { label: 'Iraq', value: 'IQ' },
            { label: 'Irlande', value: 'IE' },
            { label: 'Islande', value: 'IS' },
            { label: 'Israël', value: 'IL' },
            { label: 'Italie', value: 'IT' },
            { label: 'Jamaïque', value: 'JM' },
            { label: 'Japon', value: 'JP' },
            { label: 'Jordanie', value: 'JO' },
            { label: 'Kazakhstan', value: 'KZ' },
            { label: 'Kenya', value: 'KE' },
            { label: 'Kirghizistan', value: 'KG' },
            { label: 'Kiribati', value: 'KI' },
            { label: 'Koweït', value: 'KW' },
            { label: 'Lao, République démocratique populaire', value: 'LA' },
            { label: 'Lesotho', value: 'LS' },
            { label: 'Lettonie', value: 'LV' },
            { label: 'Liban', value: 'LB' },
            { label: 'Libéria', value: 'LR' },
            { label: 'Libye', value: 'LY' },
            { label: 'Liechtenstein', value: 'LI' },
            { label: 'Lituanie', value: 'LT' },
            { label: 'Luxembourg', value: 'LU' },
            { label: 'Macao', value: 'MO' },
            { label: 'Macédoine, l\'ex-République yougoslave de', value: 'MK' },
            { label: 'Madagascar', value: 'MG' },
            { label: 'Malaisie', value: 'MY' },
            { label: 'Malawi', value: 'MW' },
            { label: 'Maldives', value: 'MV' },
            { label: 'Mali', value: 'ML' },
            { label: 'Malte', value: 'MT' },
            { label: 'Mariannes du nord, Iles', value: 'MP' },
            { label: 'Marshall, Iles', value: 'MH' },
            { label: 'Martinique', value: 'MQ' },
            { label: 'Maurice', value: 'MU' },
            { label: 'Mauritanie', value: 'MR' },
            { label: 'Mayotte', value: 'YT' },
            { label: 'Mexique', value: 'MX' },
            { label: 'Micronésie, Etats Fédérés de', value: 'FM' },
            { label: 'Moldova, République de', value: 'MD' },
            { label: 'Monaco', value: 'MC' },
            { label: 'Mongolie', value: 'MN' },
            { label: 'Monténégro', value: 'ME' },
            { label: 'Montserrat', value: 'MS' },
            { label: 'Mozambique', value: 'MZ' },
            { label: 'Myanmar', value: 'MM' },
            { label: 'Namibie', value: 'NA' },
            { label: 'Nauru', value: 'NR' },
            { label: 'Népal', value: 'NP' },
            { label: 'Nicaragua', value: 'NI' },
            { label: 'Niger', value: 'NE' },
            { label: 'Nigéria', value: 'NG' },
            { label: 'Norfolk, Ile', value: 'NF' },
            { label: 'Norvège', value: 'NO' },
            { label: 'Nouvelle-Calédonie', value: 'NC' },
            { label: 'Nouvelle-Zélande', value: 'NZ' },
            { label: 'Oman', value: 'OM' },
            { label: 'Ouganda', value: 'UG' },
            { label: 'Ouzbékistan', value: 'UZ' },
            { label: 'Pakistan', value: 'PK' },
            { label: 'Palaos', value: 'PW' },
            { label: 'Palestine, Etat de', value: 'PS' },
            { label: 'Panama', value: 'PA' },
            { label: 'Papouasie-Nouvelle-Guinée', value: 'PG' },
            { label: 'Paraguay', value: 'PY' },
            { label: 'Pays-Bas', value: 'NL' },
            { label: 'Pérou', value: 'PE' },
            { label: 'Philippines', value: 'PH' },
            { label: 'Pologne', value: 'PL' },
            { label: 'Polynésie française', value: 'PF' },
            { label: 'Porto Rico', value: 'PR' },
            { label: 'Portugal', value: 'PT' },
            { label: 'Qatar', value: 'QA' },
            { label: 'République arabe syrienne', value: 'SY' },
            { label: 'République centrafricaine', value: 'CF' },
            { label: 'Réunion', value: 'RE' },
            { label: 'Roumanie', value: 'RO' },
            { label: 'Royaume-Uni de Grande-Bretagne et d\'Irlande du Nord', value: 'GB' },
            { label: 'Russie, Fédération de', value: 'RU' },
            { label: 'Rwanda', value: 'RW' },
            { label: 'Saint-Barthélemy', value: 'BL' },
            { label: 'Saint-Marin', value: 'SM' },
            { label: 'Saint-Martin (partie française)', value: 'MF' },
            { label: 'Saint-Martin (partie néerlandaise)', value: 'SX' },
            { label: 'Saint-Pierre-et-Miquelon', value: 'PM' },
            { label: 'Saint-Vincent-et-les-Grenadines', value: 'VC' },
            { label: 'Sainte-Hélène, Ascension et Tristan da Cunha', value: 'SH' },
            { label: 'Samoa', value: 'WS' },
            { label: 'Samoa américaines', value: 'AS' },
            { label: 'Sao Tomé-et-Principe', value: 'ST' },
            { label: 'Sénégal', value: 'SN' },
            { label: 'Serbie', value: 'RS' },
            { label: 'Seychelles', value: 'SC' },
            { label: 'Sierra Leone', value: 'SL' },
            { label: 'Singapour', value: 'SG' },
            { label: 'Slovaquie', value: 'SK' },
            { label: 'Slovénie', value: 'SI' },
            { label: 'Somalie', value: 'SO' },
            { label: 'Soudan', value: 'SD' },
            { label: 'Soudan du Sud', value: 'SS' },
            { label: 'Sri Lanka', value: 'LK' },
            { label: 'Suède', value: 'SE' },
            { label: 'Suisse', value: 'CH' },
            { label: 'Suriname', value: 'SR' },
            { label: 'Swaziland', value: 'SZ' },
            { label: 'Tadjikistan', value: 'TJ' },
            { label: 'Taïwan, Province de Chine', value: 'TW' },
            { label: 'Tanzanie, République unie de', value: 'TZ' },
            { label: 'Tchad', value: 'TD' },
            { label: 'Tchèque, République', value: 'CZ' },
            { label: 'Thaïlande', value: 'TH' },
            { label: 'Togo', value: 'TG' },
            { label: 'Tokelau', value: 'TK' },
            { label: 'Tonga', value: 'TO' },
            { label: 'Trinité-et-Tobago', value: 'TT' },
            { label: 'Tunisie', value: 'TN' },
            { label: 'Turkménistan', value: 'TM' },
            { label: 'Turquie', value: 'TR' },
            { label: 'Tuvalu', value: 'TV' },
            { label: 'Ukraine', value: 'UA' },
            { label: 'Uruguay', value: 'UY' },
            { label: 'Vanuatu', value: 'VU' },
            { label: 'Venezuela (République bolivarienne du)', value: 'VE' },
            { label: 'Viet Nam', value: 'VN' },
            { label: 'Zambie', value: 'ZM' },
            { label: 'Zimbabwe', value: 'ZW' }
        ];
    }

    get legalFormOptions() {
        return [
            { label: 'SA — Société Anonyme', value: 'SA' },
            { label: 'SAS — Société Anonyme Simplifiée', value: 'SAS' },
            { label: 'SARL — Société à Responsabilité Limitée', value: 'SARL' },
            { label: 'SNC — Société en Nom Collectif', value: 'SNC' },
            { label: 'SCS — Société en Commandite Simple', value: 'SCS' },
            { label: 'SCA — Société en Commandite par Actions', value: 'SCA' },
            { label: 'EI — Entreprise individuelle', value: 'EI' },
            { label: 'AUTRE — Autre forme juridique', value: 'AUTRE' }
        ];
    }

    get civilityOptions() {
        return [
            { label: 'M.', value: 'M.' },
            { label: 'Mme.', value: 'Mme.' }
        ];
    }

    get languageOptions() {
        return [
            { label: 'Français', value: 'FR' },
            { label: 'Anglais', value: 'EN' },
            { label: 'Arabe', value: 'AR' }
        ];
    }

    get timezoneOptions() {
        return [
            { label: 'WET - Western European Time (Africa/Casablanca)', value: 'Africa/Casablanca' }
        ];
    }

    get companyTypeOptions() {
        return [
            { label: 'Manufacture', value: 'Manufacture' },
            { label: 'Service', value: 'Service' },
            { label: 'Médecin', value: 'Médecin' },
            { label: 'Avocat', value: 'Avocat' },
            { label: 'Notaire', value: 'Notaire' },
            { label: 'Laboratoire', value: 'Laboratoire' },
            { label: 'Clinique', value: 'Clinique' }
        ];
    }

    get categoryOptions() {
        return [
            { label: 'Service et ouvrage', value: 'Service et ouvrage' },
            { label: 'Produits de marché', value: 'Produits de marché' },
            { label: "Systèmes d'informations", value: "Systèmes d'informations" }
        ];
    }

    // Navigation Getters
    get isStep1() { return this.currentStep === 1; }
    get isStep2() { return this.currentStep === 2; }
    get isStep3() { return this.currentStep === 3; }
    get isStep4() { return this.currentStep === 4; }
    get isStep5() { return this.currentStep === 5; }
    get nextLabel() { 
        if (this.currentStep === 4) return 'Soumettre';
        return 'Suivant';
    }
    get showPrev() { return this.currentStep > 1 && this.currentStep < 5; }
    get showActionBar() { return this.currentStep < 5; }

    // Sidebar Classes
    get step1Class() { return this.currentStep === 1 ? 'step-active' : ''; }
    get step2Class() { return this.currentStep === 2 ? 'step-active' : ''; }
    get step3Class() { return this.currentStep === 3 ? 'step-active' : ''; }
    get step4Class() { return this.currentStep === 4 ? 'step-active' : ''; }
    get step5Class() { return this.currentStep === 5 ? 'step-active' : ''; }

    // Conditionals
    get isCertOther() { return true; } // Always show "autre" input according to user request
    get hsePolicyLabel() { return this.registrationData.hsePolicy ? 'Oui' : 'Non'; }
    get isLegalFormOther() { return this.registrationData.formeJuridique === 'AUTRE'; }
    @track filesToUpload = [];

    // Metrics getters
    get currentEffectifTotal() {
        return this.registrationData[`effectifTotal${this.selectedMetricsYear}`] || 0;
    }

    get currentEffectifEncadrement() {
        return this.registrationData[`effectifEncadrement${this.selectedMetricsYear}`] || 0;
    }

    get effectifTotalLabel() {
        return `Effectif Total (${this.selectedMetricsYear})`;
    }

    get effectifEncadrementLabel() {
        return `Effectif Encadrement (${this.selectedMetricsYear})`;
    }

    get isMorocco() { return this.registrationData.country === 'MA'; }
    get isFrance() { return this.registrationData.country === 'FR'; }
    get isOtherCountry() { return this.registrationData.country !== 'MA' && this.registrationData.country !== 'FR'; }
    
    get documentsToUpload() {
        let docs;
        if (this.isMorocco) {
            docs = [
                { label: 'Attestation RC', name: 'attestationRCData' },
                { label: 'Attestation RIB', name: 'ribData' },
                { label: 'Attestation TVA', name: 'attestationTVAData' },
                { label: 'ICE', name: 'iceData' },
                { label: 'Identifiant Fiscal', name: 'ifData' },
                { label: 'Présentation Commerciale', name: 'presentationCommercialeData' },
                { label: 'Statut', name: 'statutData' },
                { label: 'Attestation régularité fiscale', name: 'attestationRegulariteFiscaleData', isSmart: false }
            ];
        } else if (this.isFrance) {
            docs = [
                 { label: 'Attestation d\'assurance (AT)', name: 'attestationATData' },
                 { label: 'Attestation d\'assurance (RC)', name: 'attestationRCData' },
                 { label: 'Attestation RIB', name: 'attestationRIBData' },
                 { label: 'ICE', name: 'iceData' }
            ];
        } else {
             // Other countries
             docs = [
                 { label: 'Attestation d\'assurance (AT)', name: 'attestationATData' },
                 { label: 'Attestation d\'assurance (RC)', name: 'attestationRCData' },
                 { label: 'Attestation RIB', name: 'attestationRIBData' },
                 { label: 'ICE', name: 'iceData' }
            ];
        }

        return docs.map(doc => {
            const file = this.filesToUpload.find(f => f.formName === doc.name) || null;
            
            let fileCardClass = 'file-confirmed';
            let fileStatusText = "Fichier prêt pour l'envoi";
            let fileStatusClass = 'file-status';
            
            return {
                ...doc,
                file,
                fileCardClass,
                fileStatusText,
                fileStatusClass,
                showRescan: false,
                showViewResults: false
            };
        });
    }

    get standardDocuments() {
        return this.documentsToUpload.filter(doc => !doc.isSmart);
    }
    
    get smartDocuments() {
        return this.documentsToUpload.filter(doc => doc.isSmart);
    }

    // Handlers
    handleInputChange(event) {
        const field = event.target.name;
        const type = event.target.type;
        let val = event.target.value;

        if (type === 'checkbox') {
            val = event.target.checked;
        } else if (event.target.tagName === 'LIGHTNING-RADIO-GROUP') {
            val = (val === 'true' || val === true);
        }
        
        this.registrationData = { ...this.registrationData, [field]: val };

        // Handle logical overrides
        if (field === 'country') {
            this.handleCountryReset(val);
        }
    }

    handleCountryReset(country) {
        const resetData = { ...this.registrationData };
        if (country === 'MA') {
            resetData.siret = '';
            resetData.tva = '';
            resetData.identifiantFiscal1 = '';
            resetData.identifiantFiscal2 = '';
        } else if (country === 'FR') { // Updated to code ISO
            resetData.ice = '';
            resetData.rc = '';
            resetData.identifiantFiscal = '';
            resetData.identifiantFiscal1 = '';
            resetData.identifiantFiscal2 = '';
        } else {
            // All other countries
            resetData.ice = '';
            resetData.rc = '';
            resetData.identifiantFiscal = '';
            resetData.siret = '';
            resetData.tva = '';
        }
        this.registrationData = resetData;
    }

    @track selectedCertValue = null;

    handleCertChange(event) {
        const selectedValue = event.detail.value;
        if (selectedValue) {
            const certs = Array.isArray(this.registrationData.certifications) 
                ? [...this.registrationData.certifications] 
                : [];
            
            if (!certs.includes(selectedValue)) {
                certs.push(selectedValue);
                this.registrationData = { ...this.registrationData, certifications: certs };
            }
            
            // Reset the combobox selection
            // We use a small timeout to ensure the combobox internal state clears after selection
            this.selectedCertValue = selectedValue; // Temporarily set to satisfy change
            setTimeout(() => {
                this.selectedCertValue = null;
            }, 50);
        }
    }

    handleRemoveCert(event) {
        const certToRemove = event.detail.name; // Pill sends name or label
        let certs = Array.isArray(this.registrationData.certifications) ? this.registrationData.certifications : [];
        certs = certs.filter(c => c !== certToRemove);
        this.registrationData = { ...this.registrationData, certifications: certs };
    }

    get yearOptions() {
        return [2026, 2025, 2024].map(year => ({
            year: year,
            cssClass: this.selectedMetricsYear === year ? 'year-btn active' : 'year-btn'
        }));
    }

    handleMetricsYearChange(event) {
        const year = parseInt(event.currentTarget.dataset.year, 10);
        this.selectedMetricsYear = year;
    }

    handleMetricChange(event) {
        const field = event.target.name;
        const value = event.target.value;
        const fieldKey = `${field}${this.selectedMetricsYear}`;
        this.registrationData = { ...this.registrationData, [fieldKey]: value };
    }

    handleOtherCertKeydown(event) {
        if (event.keyCode === 13) { // Enter key
            const val = event.target.value.trim();
            if (val) {
                const certs = Array.isArray(this.registrationData.certifications) 
                    ? [...this.registrationData.certifications] 
                    : [];
                if (!certs.includes(val)) {
                    certs.push(val);
                    this.registrationData = { 
                        ...this.registrationData, 
                        certifications: certs,
                        certificationsAutre: '' 
                    };
                }
                event.target.value = '';
            }
        }
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        const fieldName = event.target.name;
        console.log('Upload détecté pour :', fieldName);
        const docInfo = this.documentsToUpload.find(d => d.name === fieldName);
        const targetLabel = docInfo ? docInfo.label : 'Document';

        if (file) {
            // Validation: Max 5MB
            if (file.size > 5000000) {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Erreur',
                        message: `Le fichier ${file.name} dépasse la taille limite de 5MB.`,
                        variant: 'error'
                    })
                );
                event.target.value = null; // Reset input
                return;
            }

            const reader = new FileReader();
            reader.onload = () => {
                const base64 = reader.result.split(',')[1];
                const extension = file.name.split('.').pop();
                const renamedFile = `${targetLabel}.${extension}`;
                
                // Update or Add to files array
                const existingIndex = this.filesToUpload.findIndex(f => f.formName === fieldName);
                if (existingIndex > -1) {
                    this.filesToUpload[existingIndex] = {
                        formName: fieldName,
                        fileName: renamedFile,
                        base64Data: base64,
                        contentType: file.type
                    };
                } else {
                    this.filesToUpload.push({
                        formName: fieldName,
                        fileName: renamedFile,
                        base64Data: base64,
                        contentType: file.type
                    });
                }
                
                // Success message for file upload
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Succès',
                        message: `Fichier ${targetLabel} prêt pour l'envoi.`,
                        variant: 'success'
                    })
                );
            };
            reader.readAsDataURL(file);
        }
    }

    handleRemoveFile(event) {
        const fieldName = event.currentTarget.dataset.fieldName;
        this.filesToUpload = this.filesToUpload.filter(f => f.formName !== fieldName);

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Fichier supprimé',
                message: 'Le fichier a été supprimé avec succès.',
                variant: 'info'
            })
        );
    }

    handleNext() {
        // Reset error message
        this.errorMessage = '';

        // Validation check for the current step
        const allInputs = [...this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-checkbox-group, lightning-radio-group')];
        const isInputsValid = allInputs.reduce((validSoFar, inputCmp) => {
                inputCmp.reportValidity();
                return validSoFar && inputCmp.checkValidity();
            }, true);

        if (isInputsValid) {
            if (this.currentStep === 4) {
                // Submit only at step 4
                this.handleSubmit();
            } else {
                // Just move to next step without saving
                this.currentStep += 1;
            }
            window.scrollTo(0, 0);
        } else {
            this.errorMessage = 'Veuillez corriger les erreurs signalées dans le formulaire (champs obligatoires manquants ou format incorrect).';
            // Scroll to the first invalid input for better UX
            const firstInvalid = allInputs.find(input => !input.checkValidity());
            if (firstInvalid) {
                firstInvalid.focus();
            } else {
                window.scrollTo(0, 0);
            }
        }
    }

    handlePrev() {
        if (this.currentStep > 1 && this.currentStep < 5) {
            this.currentStep--;
        }
    }

    handleFinish() {
        window.location.reload();
    }

    handleGoToLogin() {
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: {
                name: 'Login'
            }
        });
    }

    get nextLabel() {
        return this.currentStep === 4 ? 'Soumettre' : 'Suivant';
    }

    get showPrev() {
        return this.currentStep > 1 && this.currentStep < 5;
    }

    get showActionBar() {
        return this.currentStep < 5;
    }

    handleStepClick(event) {
        const step = parseInt(event.target.dataset.step, 10);
        if (step < this.currentStep) {
            this.currentStep = step;
        }
    }

    // ARF logic removed

    prepareDataForSubmission() {
        const submissionData = { ...this.registrationData };
        
        // Add country label for custom picklist
        const countryObj = this.countryOptions.find(opt => opt.value === submissionData.country);
        if (countryObj) {
            submissionData.countryLabel = countryObj.label;
        }

        // Include record ID for updates if it exists
        if (this.accountId) {
            submissionData.id = this.accountId;
        }

        // Ensure values are numbers or strings as expected by Salesforce
        const safeNum = (v) => (v === undefined || v === null || v === '') ? 0 : v;

        // Concatenate metrics into single fields: "2026,2025,2024"
        submissionData.effectifTotal = `${safeNum(this.registrationData.effectifTotal2026)},${safeNum(this.registrationData.effectifTotal2025)},${safeNum(this.registrationData.effectifTotal2024)}`;
        submissionData.effectifEncadrement = `${safeNum(this.registrationData.effectifEncadrement2026)},${safeNum(this.registrationData.effectifEncadrement2025)},${safeNum(this.registrationData.effectifEncadrement2024)}`;
        
        // Combine certifications array + certificationsAutre into comma separated string
        let certs = Array.isArray(this.registrationData.certifications) 
            ? [...this.registrationData.certifications] 
            : (this.registrationData.certifications ? [this.registrationData.certifications] : []);
        if (this.registrationData.certificationsAutre) {
            certs.push(this.registrationData.certificationsAutre);
        }
        submissionData.certifications = certs.join(',');
        
        // Clean up temporary UI fields
        delete submissionData.effectifTotal2024;
        delete submissionData.effectifTotal2025;
        delete submissionData.effectifTotal2026;
        delete submissionData.effectifEncadrement2024;
        delete submissionData.effectifEncadrement2025;
        delete submissionData.effectifEncadrement2026;
        delete submissionData.certificationsAutre;

        return submissionData;
    }

    handleSubmit() {
        const submissionData = this.prepareDataForSubmission();
        const jsonDataString = JSON.stringify(submissionData);
        console.log('Envoi au serveur :', jsonDataString);
        console.log('Fichiers à envoyer :', this.filesToUpload.length);

        submitRegistration({ jsonData: jsonDataString, files: this.filesToUpload })
            .then(result => {
                this.accountId = result;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Succès',
                        message: 'Votre demande d\'inscription a été soumise avec succès.',
                        variant: 'success'
                    })
                );
                this.currentStep = 5; // Step 5: Success
            })
            .catch(error => {
                console.error('Erreur détaillée :', JSON.stringify(error));
                
                let msg = error.body ? error.body.message : (error.message || 'Une erreur est survenue');
                
                // Friendly error for duplicates
                if (msg && (msg.includes('DUPLICATE_VALUE') || msg.includes('Duplicate'))) {
                    msg = 'Un compte ou un contact avec ces informations existe déjà. Veuillez vérifier vos saisies.';
                }

                this.errorMessage = msg;
                window.scrollTo(0, 0);

                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Erreur',
                        message: msg,
                        variant: 'error'
                    })
                );
            });
    }

    handlePrev() {
        if (this.currentStep > 1) {
            this.currentStep -= 1;
        }
    }

    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Succès',
                message: uploadedFiles.length + ' fichier(s) téléchargé(s) avec succès.',
                variant: 'success'
            })
        );
    }

    handleFinish() {
        // Redirect to a logout or homepage if needed
        window.location.reload(); 
    }
}