import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getUserDetails from '@salesforce/apex/UserProfileController.getUserDetails';
import updateUserDetails from '@salesforce/apex/UserProfileController.updateUserDetails';

export default class UserProfileManager extends NavigationMixin(LightningElement) {
    @track activeTab = 'info';
    @track userData = {};
    @track companyData = {};
    isLoading = true;

    @wire(getUserDetails)
    wiredUserDetails({ error, data }) {
        if (data) {
            // Lecture simplifiée sans points (.) complexes pour éviter les crashs
            this.userData = {
                firstName: data.FirstName,
                lastName: data.LastName,
                email: data.Email,
                phone: data.Phone,
                street: data.Street,
                city: data.City,
                country: data.Country,
                otherPhone: data.OtherPhone,
                languages: data.Languages,
                timezone: data.Timezone
            };
            this.companyData = {
                name: data.CompanyName,
                phone: data.CompanyPhone,
                website: data.CompanyWebsite,
                address: data.FullAddress
            };
            this.isLoading = false;
        } else if (error) {
            this.isLoading = false;
            console.error(error);
        }
    }

    handleInputChange(event) {
        const field = event.target.dataset.field;
        this.userData[field] = event.target.value;
    }

    handleSave() {
        this.isLoading = true;
        updateUserDetails({ 
            firstName: this.userData.firstName, 
            lastName: this.userData.lastName, 
            phone: this.userData.phone, 
            street: this.userData.street,
            city: this.userData.city,
            country: this.userData.country,
            otherPhone: this.userData.otherPhone,
            languages: this.userData.languages,
            timezone: this.userData.timezone
        })
        .then(() => {
            this.isLoading = false;
            this.dispatchEvent(new ShowToastEvent({
                title: 'Succès', message: 'Profil mis à jour', variant: 'success'
            }));
        })
        .catch(error => {
            this.isLoading = false;
            console.error(error);
        });
    }

    handlePasswordChange() {
    console.log('Tentative de redirection vers Check Password');
    this[NavigationMixin.Navigate]({
        type: 'comm__namedPage',
        attributes: {
            name: 'Check_Password' // Tiré de ta capture d'écran
        }
    });
}

    handleTabChange(event) { this.activeTab = event.currentTarget.dataset.tab; }
    
    get infoClass() { return this.activeTab === 'info' ? 'tab-item active' : 'tab-item'; }
    get companyClass() { return this.activeTab === 'company' ? 'tab-item active' : 'tab-item'; }
    get securityClass() { return this.activeTab === 'security' ? 'tab-item active' : 'tab-item'; }

    get isInfoTabActive() { return this.activeTab === 'info'; }
    get isCompanyTabActive() { return this.activeTab === 'company'; }
    get isSecurityTabActive() { return this.activeTab === 'security'; }
}