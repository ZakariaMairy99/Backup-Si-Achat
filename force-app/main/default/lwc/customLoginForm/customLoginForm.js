import { LightningElement, api, track } from 'lwc';
import loginUser from '@salesforce/apex/CustomLoginController.loginUser';
import ATLANTA_LOGO from '@salesforce/resourceUrl/AtlantaSanadLogoPortal';

export default class CustomLoginForm extends LightningElement {
    @api startUrl = '';
    @track username = '';
    @track password = '';
    @track errorMessage = '';
    @track isLoading = false;

    logoUrl = ATLANTA_LOGO;

    handleUsernameChange(event) {
        this.username = event.target.value;
    }

    handlePasswordChange(event) {
        this.password = event.target.value;
    }

    handleLogin() {
        this.errorMessage = '';
        this.isLoading = true;

        const redirectUrl = this.startUrl ? this.startUrl : '/';

        loginUser({ 
            username: this.username, 
            password: this.password, 
            startUrl: redirectUrl 
        })
        .then((result) => {
            if (result) {
                window.location.href = result;
            }
        })
        .catch((error) => {
            this.isLoading = false;
            this.errorMessage = error.body ? error.body.message : 'Une erreur est survenue lors de la connexion.';
            console.error('Login error:', error);
        });
    }
}