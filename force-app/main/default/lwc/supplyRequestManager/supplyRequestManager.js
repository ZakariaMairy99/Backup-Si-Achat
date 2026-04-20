import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import PURCHASING_LINE_OBJECT from '@salesforce/schema/PurchasingLine__c';
import UNIT_FIELD from '@salesforce/schema/PurchasingLine__c.UnitOfMeasure__c';
import searchProducts from '@salesforce/apex/SupplyRequestController.searchProducts';
import saveLines from '@salesforce/apex/SupplyRequestController.saveLines';

export default class SupplyRequestManager extends LightningElement {
    @api recordId; // ID de la Demande Parent
    @track rows = []; // Notre liste de lignes
    @track isLoading = false;
    
    // Pour gérer les Picklists dynamiquement
    unitOptions = [];
    
    // 1. Récupérer les métadonnées de l'objet pour la picklist
    @wire(getObjectInfo, { objectApiName: PURCHASING_LINE_OBJECT })
    objectInfo;

    // 2. Récupérer les valeurs de la Picklist "Unité"
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: UNIT_FIELD })
    wiredPicklists({ error, data }) {
        if (data) {
            this.unitOptions = data.values;
        }
    }

    connectedCallback() {
        this.handleAddRow(); // Ajouter une ligne vide au démarrage
    }

    // --- GESTION DU TABLEAU ---

    handleAddRow() {
        this.rows.push({
            id: Date.now(), // ID unique temporaire
            selectedProduct: false,
            productId: null,
            productName: '',
            productCode: '',
            unitPrice: 0,
            quantity: 1,
            unit: '',
            totalCost: 0,
            searchResults: null
        });
    }

    handleDeleteRow(event) {
        const index = event.target.dataset.index;
        this.rows.splice(index, 1);
        if(this.rows.length === 0) this.handleAddRow();
    }

    // --- GESTION DE LA RECHERCHE PRODUIT ---

    handleSearchChange(event) {
        const index = event.target.dataset.index;
        const searchTerm = event.target.value;

        if (searchTerm.length > 1) {
            searchProducts({ searchTerm: searchTerm })
                .then(result => {
                    // On transforme le résultat pour l'affichage
                    const formattedResults = result.map(prod => {
                        let price = 0;
                        if(prod.PricebookEntries && prod.PricebookEntries.length > 0) {
                            price = prod.PricebookEntries[0].UnitPrice;
                        }
                        return { Id: prod.Id, Name: prod.Name, ProductCode: prod.ProductCode, Price: price };
                    });
                    this.rows[index].searchResults = formattedResults;
                })
                .catch(error => {
                    console.error(error);
                });
        } else {
            this.rows[index].searchResults = null;
        }
    }

    handleSelectProduct(event) {
        const index = event.currentTarget.dataset.index;
        const prodId = event.currentTarget.dataset.id;
        const prodName = event.currentTarget.dataset.name;
        const prodPrice = event.currentTarget.dataset.price;

        // Mise à jour de la ligne
        this.rows[index].selectedProduct = true;
        this.rows[index].productId = prodId;
        this.rows[index].productName = prodName;
        this.rows[index].unitPrice = prodPrice;
        this.rows[index].searchResults = null;
        
        this.calculateTotal(index);
    }

    handleRemoveProduct(event) {
        const index = event.target.dataset.index;
        this.rows[index].selectedProduct = false;
        this.rows[index].productId = null;
        this.rows[index].unitPrice = 0;
        this.calculateTotal(index);
    }

    // --- GESTION DES VALEURS ---

    handleQuantityChange(event) {
        const index = event.target.dataset.index;
        this.rows[index].quantity = event.target.value;
        this.calculateTotal(index);
    }

    handleUnitChange(event) {
        const index = event.target.dataset.index;
        this.rows[index].unit = event.target.value;
    }

    calculateTotal(index) {
        const row = this.rows[index];
        if(row.unitPrice && row.quantity) {
            row.totalCost = (row.unitPrice * row.quantity).toFixed(2);
        } else {
            row.totalCost = 0;
        }
    }

    // --- SAUVEGARDE ---

    get isSaveDisabled() {
        // Désactiver si aucune ligne n'a de produit sélectionné
        return !this.rows.some(row => row.productId);
    }

    handleSave() {
        this.isLoading = true;
        
        // Préparation des données pour Apex
        const linesToSave = this.rows
            .filter(row => row.productId) // Garder seulement les lignes remplies
            .map(row => {
                return {
                    sobjectType: 'PurchasingLine__c', // Nom API Objet
                    Product__c: row.productId,
                    Quantity__c: row.quantity,
                    UnitOfMeasure__c: row.unit,
                    Total_Cost__c: row.totalCost
                };
            });

        saveLines({ lines: linesToSave, parentId: this.recordId })
            .then(() => {
                this.showToast('Succès', 'Les lignes ont été ajoutées avec succès', 'success');
                this.rows = [];
                this.handleAddRow();
                // Rafraîchir la page standard pour voir les nouvelles lignes
                eval("$A.get('e.force:refreshView').fire();");
            })
            .catch(error => {
                this.showToast('Erreur', error.body.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}