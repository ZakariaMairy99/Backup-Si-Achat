import { LightningElement,track,api,wire } from 'lwc';
import myImage from '@salesforce/resourceUrl/allianzLogo';
import Phone from '@salesforce/schema/Account.Phone';
import ajouerUnfournisseurEnAttente from '@salesforce/apex/Lwc014_AjouterFournisseurController.ajouerUnfournisseurEnAttente';

export default class Lwc014_AjouterFournisseur extends LightningElement {
    LogoAllianz = myImage;
    @track isLoading = false; // Property to track loading state
    @track isSubmitted = false; // Track if the submission was successful
    @track showError  = false; 
    @track fileName = '';
    @track selectedFiles = []; // Store raw selected files
    @track files = {};





    civilites = [
        { label: 'Société', value: 'Company' },
        { label: 'Autre organisation', value: 'Other organization' },
        { label: 'Madame', value: 'Ms.' },
        { label: 'Madame et Monsieur', value: 'Mr. And Mrs.' },
        { label: 'Monsieur', value: 'Mr.' },
    ];

    optionsLanguages = [
        { label: 'Français', value: 'FR' },
        { label: 'Anglais', value: 'EN' },
        { label: 'Arabe', value: 'AR' }
    ]

    @track informationFournisseur = {}
    @track listDocumentsId = [];
    @track fournisseurToInsert = {};

    connectedCallback(){
        console.log('Connected Callback');
        this.informationFournisseur = {
            civilite: '',
            nomFournisseur: '',
            email: '',
            phone: '',
            adresse : {
                street : '',
                city : '',
                country : '',
                postalcode : ''
            }
        }

    }

    handleChangeCivilite(event){
        // console.log('Civilite : ', event.detail.value);
        this.informationFournisseur.civilite = event.detail.value;
    }
    handleChangeNomFournisseur(event){
        // console.log('Nom Fournisseur : ', event.detail.value);
        this.informationFournisseur.nomFournisseur = event.detail.value;
    }
    handleChangeEmail(event){
        // console.log('Email : ', event.detail.value);
        this.informationFournisseur.email = event.detail.value;
    }
    handleChangePhone(event){
        // console.log('Phone : ', event.detail.value);
        this.informationFournisseur.phone = event.detail.value;
    }
    handleChangeAdresse(event){
        // console.log('Adresse : ', JSON.stringify(event.detail));
        this.informationFournisseur.adresse.street = event.detail.street;
        this.informationFournisseur.adresse.city = event.detail.city;
        this.informationFournisseur.adresse.country = event.detail.country;
        this.informationFournisseur.adresse.postalcode = event.detail.postalCode;
    }

   

    // Function to convert file to base64 during form submission
    convertFilesToBase64() {
        const promises = [];
        this.selectedFiles.forEach(file => {
            promises.push(
                new Promise((resolve, reject) => {
                    const reader = new FileReader();
                    reader.onload = () => {
                        const fileContents = reader.result;
                        const base64Mark = 'base64,';
                        const dataStart = fileContents.indexOf(base64Mark) + base64Mark.length;
                        const base64Data = fileContents.substring(dataStart);

                        resolve({
                            fileName: file.name,
                            base64Data: encodeURIComponent(base64Data)
                        });
                    };
                    reader.onerror = () => reject(new Error('File reading error'));
                    reader.readAsDataURL(file);
                })
            );
        });
        return Promise.all(promises);
    }    
        handleClick(event) {
            // Use event to get the file input element and trigger a click
            const fileInput = this.template.querySelector(`input[data-file-id="${event.currentTarget.dataset.fileId}"]`);
            if (fileInput) {
                fileInput.click();
            }
        }
    
        handleFileChange(event) {
            const fileId = event.target.dataset.fileId;
            const file = event.target.files[0];
    
            if (file) {
                this.files[fileId] = file; // Store the file in the files object
                this.selectedFiles.push(file); // Add file to the selectedFiles array
                this.template.querySelector(`p.file-name[data-file-id="${fileId}"]`).textContent = `Selected file: ${file.name}`;
                this.template.querySelector(`button.remove-file[data-file-id="${fileId}"]`).classList.remove('hidden');
            } else {
                this.files[fileId] = null;
                this.template.querySelector(`p.file-name[data-file-id="${fileId}"]`).textContent = '';
                this.template.querySelector(`button.remove-file[data-file-id="${fileId}"]`).classList.add('hidden');
            }
        }
    
        handleRemoveFile(event) {
            event.stopPropagation(); // Prevent click from bubbling up
            const fileId = event.currentTarget.dataset.fileId;
            this.files[fileId] = null; // Remove file from the files object
            this.selectedFiles = this.selectedFiles.filter(file => file.name !== this.files[fileId]?.name); // Remove file from the selectedFiles array
            this.template.querySelector(`p.file-name[data-file-id="${fileId}"]`).textContent = '';
            this.template.querySelector(`button.remove-file[data-file-id="${fileId}"]`).classList.add('hidden');
            this.template.querySelector(`input[data-file-id="${fileId}"]`).value = ''; // Clear the input
        }
    
        handleGoBack() {
            // Reload the current page
            window.location.reload();
        }
        
        async submitFournisseur() {
            // Validate form fields
            const allInputs = this.template.querySelectorAll('lightning-input');
            let isValid = true;
        
            allInputs.forEach(input => {
                if (input.dataset.required === "true" && !input.value) {
                    input.setCustomValidity("Ce champ est requis"); // Set the custom error message
                    input.reportValidity(); // Display the error
                    isValid = false;
                } else {
                    input.setCustomValidity(""); // Clear the error
                }
            });
        
            console.log('Fournisseur à insérer : ', JSON.stringify(this.informationFournisseur));
        
            if (isValid) {
                console.log('Form is valid');
                this.isLoading = true; // Show spinner
                this.showError = false;
                this.isSubmitted = false;
                try {
                    // Convert files to base64
                    const base64Files = await this.convertFilesToBase64();
                    console.log('Converted files:', base64Files);
        
                    // Proceed with form submission
                    const result = await ajouerUnfournisseurEnAttente({
                        fournisseurEnAttente: this.informationFournisseur,
                        filesData: base64Files
                    });
        
                    console.log('Résultat Apex : ', JSON.stringify(result));
        
                    // Check if Apex response indicates success
                    if (result.IsSuccess) {
                        console.log(result.msg);
                        this.isSubmitted = true; // Mark as submitted when successful
                    } else {
                        // Show error message from the Apex result if it failed
                        console.error('Erreur: ', result.msg);
                        this.errorMessage = result.msg;
                        this.showError = true; // Show error message

                    }
        
                } catch (error) {
                    // Handle error during file conversion or form submission
                    console.error('Erreur lors de la soumission : ', error);
                    this.errorMessage = 'Erreur lors de la soumission. Veuillez réessayer.';
                    this.showError = true; // Show error message
                    //this.hideErrorAfterDelay(); // Optionally hide error after a delay
                }finally {
                    this.isLoading = false; // Always hide spinner at the end
                }
            } else {
                console.log('Form is invalid');
            }
        }
        

}