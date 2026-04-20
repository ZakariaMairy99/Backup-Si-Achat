/*import { LightningElement, api, track } from 'lwc';
import getEconomatProducts from '@salesforce/apex/PurchasingLineController.getEconomatProducts';
import getInitialData from '@salesforce/apex/PurchasingLineController.getInitialData';
import getBudgetForLine from '@salesforce/apex/PurchasingLineController.getBudgetForLine';
import saveLines from '@salesforce/apex/PurchasingLineController.saveLines';
import getPurchasingLines from '@salesforce/apex/PurchasingLineController.getPurchasingLines';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';

const PAGE_SIZE = 8;

export default class AddLineModal extends LightningElement {
    @api recordId;
    @track isModalOpen = false;
    @track isLoading = false;
    @track currentView = 'catalog'; 
    @track catalogProducts = [];
    @track filteredProducts = []; 
    @track rows = []; 
    @track costCenterOptions = [];
    @track familyOptions = [];
    @track deliveryOptions = [];
    @track unitOptions = [];
    @track currentPage = 1;
    @track searchTerm = '';
    @track isSearching = false;
    @track editingLineId = null;
    @track editingLineData = null;
    @track productQuantities = {}; 
    @track existingLines = []; 

    get todayDate() {
        return new Date().toISOString().split('T')[0];
    }

    // Getters pour les classes des Tabs
    get catalogTabClass() { return `nav-item ${this.currentView === 'catalog' ? 'active' : ''}`; }
    get manualTabClass() { return `nav-item ${this.currentView === 'manual' ? 'active' : ''}`; }
    get cartTabClass() { return `nav-item ${this.currentView === 'cart' ? 'active' : ''}`; }

    get viewCatalog() { return this.currentView === 'catalog'; }
    get viewManual() { return this.currentView === 'manual'; }
    get viewCart() { return this.currentView === 'cart'; }
    get cartCount() { return this.rows.length; }

    get todayDate() {
        return new Date().toISOString().split('T')[0];
    }

    // Enrichir les lignes du panier avec les options sélectionnées pour le select custom
    get enrichedRows() {
        return this.rows.map((row, index) => {
            return {
                ...row,
                index: index,
                ccOptions: this.costCenterOptions.map(opt => ({
                    ...opt,
                    selected: opt.value === row.CostCenter__c
                })),
                minDate: this.todayDate
            };
        });
    }

    // Navigation
    showCatalog() { 
        this.currentView = 'catalog'; 
    }
    showManualForm() { this.currentView = 'manual'; }
    showCart() { this.currentView = 'cart'; }

    openModal() {
        this.isModalOpen = true;
        this.currentView = 'catalog'; // Reset sur le catalogue à l'ouverture
        this.loadInitialInfo();
        this.loadCatalog();
        this.loadExistingLines();
    }
    closeModal() { this.isModalOpen = false; }

    loadExistingLines() {
        getPurchasingLines({ purchaseOrderId: this.recordId })
            .then(res => {
                this.existingLines = res || [];
            })
            .catch(err => {
                console.error('Erreur chargement lignes existantes', err);
            });
    }

    loadInitialInfo() {
        getInitialData({ purchaseOrderId: this.recordId }).then(res => {
            this.costCenterOptions = res.ccOptions || [];
            this.familyOptions = res.familyOptions || [];
            this.deliveryOptions = res.deliveryOptions || [];
            this.unitOptions = res.unitOptions || [];
        });
    }

    loadCatalog() {
        this.isSearching = true;
        getEconomatProducts({ searchTerm: '' })
            .then(res => {
                this.catalogProducts = res || [];
                this.filteredProducts = [...this.catalogProducts];
                // Initialiser les quantités à 1 pour tous les produits du catalogue
                const newQtys = { ...this.productQuantities };
                this.catalogProducts.forEach(p => {
                    if (newQtys[p.Id] === undefined) newQtys[p.Id] = 1;
                });
                this.productQuantities = newQtys;
            })
            .catch(error => {
                console.error('Erreur chargement catalogue', error);
            })
            .finally(() => {
                this.isSearching = false;
            });
    }

    // RECHERCHE CLIENT-SIDE (Optimisée)
    handleSearch(event) {
        this.searchTerm = event.target.value.toLowerCase();
        this.currentPage = 1; // Revenir à la page 1 lors d'une recherche
        this.filteredProducts = this.catalogProducts.filter(p => {
            const name = p.Name ? p.Name.toLowerCase() : '';
            const brand = p.Marque__c ? p.Marque__c.toLowerCase() : '';
            return name.includes(this.searchTerm) || brand.includes(this.searchTerm);
        });
    }

    // PAGINATION
    get totalPages() { 
        return Math.ceil(this.filteredProducts.length / PAGE_SIZE) || 1; 
    }
    get isFirstPage() { return this.currentPage === 1; }
    get isLastPage() { return this.currentPage >= this.totalPages; }

    // C'EST CETTE VARIABLE QUE LE HTML DOIT UTILISER
    get pagedResults() {
        const start = (this.currentPage - 1) * PAGE_SIZE;
        return this.filteredProducts.slice(start, start + PAGE_SIZE);
    }

    // Enrichir les résultats paginés avec la quantité en panier
    get enrichedPagedResults() {
        return this.pagedResults.map(p => {
            const cartLines = this.rows.filter(r => r.Product__c === p.Id);
            const poLines = this.existingLines.filter(r => r.Product__c === p.Id);
            const totalQty = [...cartLines, ...poLines].reduce((sum, r) => sum + parseInt(r.Quantity__c || 0), 0);
            
            return {
                ...p,
                cartQuantity: totalQty,
                selectedQuantity: this.productQuantities[p.Id] || 1,
                displayPhoto: p.Photo_URL__c || 'https://img.icons8.com/fluency-systems-filled/96/question-mark.png' 
            };
        });
    }

    prevPage() { if (this.currentPage > 1) this.currentPage--; }
    nextPage() { if (this.currentPage < this.totalPages) this.currentPage++; }

    // GESTION QUANTITÉ DANS LE CATALOGUE
    handleIncrement(event) {
        const id = event.currentTarget.dataset.id;
        if (!this.productQuantities[id]) this.productQuantities[id] = 1;
        this.productQuantities[id]++;
        this.productQuantities = { ...this.productQuantities };
    }

    handleDecrement(event) {
        const id = event.currentTarget.dataset.id;
        if (this.productQuantities[id] > 1) {
            this.productQuantities[id]--;
            this.productQuantities = { ...this.productQuantities };
        }
    }

    handleQuantityChange(event) {
        const id = event.currentTarget.dataset.id;
        let val = parseInt(event.target.value);
        if (isNaN(val) || val < 1) val = 1;
        this.productQuantities[id] = val;
        this.productQuantities = { ...this.productQuantities };
    }

    // AJOUTER AU PANIER
    handleAddToCart(event) {
        const prodId = event.currentTarget.dataset.id;
        const p = this.catalogProducts.find(item => item.Id === prodId);
        const selectedQty = parseInt(this.productQuantities[prodId] || 1);
        
        // Définition de l'identité de l'ajout (Produit + Date + Pas encore de CC)
        const targetDate = String(this.todayDate).trim();
        const newCC = ''; 

        const identicalIdx = this.rows.findIndex(item => {
            const isSameProduct = String(item.Product__c) === String(prodId);
            const itemDate = item.DesiredDeliveryDate__c ? String(item.DesiredDeliveryDate__c).trim() : '';
            const isSameDate = itemDate === targetDate;
            
            // COMPARAISON STRICTE : On compare le CC du panier avec le CC de l'ajout (vide)
            const itemCC = item.CostCenter__c ? String(item.CostCenter__c).trim() : '';
            const isSameCC = itemCC === newCC; 
            
            return isSameProduct && isSameDate && isSameCC;
        });

        if (identicalIdx !== -1) {
            const currentQty = parseInt(this.rows[identicalIdx].Quantity__c || 0);
            const updatedRows = [...this.rows];
            updatedRows[identicalIdx] = { 
                ...this.rows[identicalIdx], 
                Quantity__c: currentQty + selectedQty 
            };
            this.rows = updatedRows;
            this.showToast('Panier mis à jour', `${p.Name} : +${selectedQty}`, 'info');
        } else {
            const familyId = p.Catalog__r?.PurchaseFamilyCode__c;
            const newRow = {
                tempId: Date.now() + prodId,
                Product__c: p.Id,
                ProductName__c: p.Name,
                brand: p.Marque__c,
                img: p.Photo_URL__c || 'https://img.icons8.com/fluency-systems-filled/96/question-mark.png',
                Unit__c: p.Unit__c,
                Quantity__c: selectedQty,
                DesiredDeliveryDate__c: targetDate,
                CostCenter__c: '',
                PurchaseFamilyCode__c: familyId,
                isManual: false
            };
            
            this.rows = [...this.rows, newRow];
            this.showToast('Succès', p.Name + ' ajouté au panier', 'success');

            if(familyId) {
                // Tentative de récupérer le budget (CC=null ici)
                getBudgetForLine({ costCenterId: null, familyCodeId: familyId })
                .then(budgetId => {
                    const finalRows = [...this.rows];
                    const idx = finalRows.findIndex(r => r.tempId === newRow.tempId);
                    if(idx !== -1) {
                        finalRows[idx] = { ...finalRows[idx], Budget__c: budgetId };
                        this.rows = finalRows;
                    }
                })
                .catch(err => console.error('Erreur budget auto', err));
            }
        }

        const qCopy = { ...this.productQuantities };
        qCopy[prodId] = 1;
        this.productQuantities = qCopy;
    }

    handleManualAddToCart() {
        const nameInput = this.template.querySelector('[data-field="ProductName__c"]');
        const brandInput = this.template.querySelector('[data-field="brand"]');
        const familyCombo = this.template.querySelector('.family-combo');
        const unitCombo = this.template.querySelector('.unit-combo'); 
        const qtyInput = this.template.querySelector('[data-field="Quantity__c"]');

        if(!nameInput.value || !familyCombo.value || !unitCombo.value) {
            this.showToast('Erreur', 'Nom, Famille et Unité sont obligatoires', 'error');
            return;
        }

        const qtyVal = Math.floor(parseInt(qtyInput.value)) || 1;
        if (qtyVal <= 0) {
            this.showToast('Erreur Quantité', 'La quantité doit être un nombre entier d\'au moins 1.', 'error');
            return;
        }

        const targetDate = String(this.todayDate).trim();
        const newCC = ''; 

        // Identité pour manuel (Nom + Date + CC vide)
        const identicalIdx = this.rows.findIndex(item => {
            const isManual = item.isManual === true;
            const isSameName = String(item.ProductName__c).toLowerCase().trim() === nameInput.value.toLowerCase().trim();
            const itemDate = item.DesiredDeliveryDate__c ? String(item.DesiredDeliveryDate__c).trim() : '';
            const itemCC = item.CostCenter__c ? String(item.CostCenter__c).trim() : '';

            return isManual && isSameName && itemDate === targetDate && itemCC === newCC;
        });

        if (identicalIdx !== -1) {
            const currentQty = parseInt(this.rows[identicalIdx].Quantity__c || 0);
            const updatedRows = [...this.rows];
            updatedRows[identicalIdx] = { 
                ...this.rows[identicalIdx], 
                Quantity__c: currentQty + qtyVal 
            };
            this.rows = updatedRows;
            this.showToast('Panier mis à jour', `Commande existante augmentée de ${qtyVal}`, 'info');
            this.showCart();
        } else {
            const newRow = {
                tempId: 'man-' + Date.now(),
                ProductName__c: nameInput.value,
                brand: brandInput.value || 'N/A',
                Unit__c: unitCombo.value,
                img: 'https://img.icons8.com/fluency-systems-filled/96/question-mark.png',
                PurchaseFamilyCode__c: familyCombo.value,
                Quantity__c: qtyVal,
                CostCenter__c: '',
                DesiredDeliveryDate__c: targetDate,
                isManual: true,
                UnitPriceHT__c: 1.0
            };

            getBudgetForLine({ costCenterId: null, familyCodeId: familyCombo.value })
                .then(budgetId => {
                    newRow.Budget__c = budgetId;
                    this.rows = [...this.rows, newRow];
                    
                    nameInput.value = '';
                    brandInput.value = '';
                    if(familyCombo) familyCombo.value = '';
                    if(unitCombo) unitCombo.value = '';
                    qtyInput.value = 1;
                    this.showToast('Succès', 'Produit spécial ajouté au panier', 'success');
                    this.showCart();
                })
                .catch(error => {
                    console.error('Erreur Budget', error);
                    this.showToast('Erreur Budget', 'Vérifiez la configuration du budget.', 'error');
                });
        }
    }

    async handleSave() {
        if(this.rows.length === 0) return;

        const today = new Date();
        today.setHours(0,0,0,0);

        // --- VALIDATIONS AVANT SAUVEGARDE ---
        for (let i = 0; i < this.rows.length; i++) {
            const row = this.rows[i];
            
            // 1. Validation Quantité (Entier > 0)
            const qty = parseInt(row.Quantity__c);
            if (isNaN(qty) || qty <= 0) {
                this.showToast('Erreur', `Quantité invalide pour ${row.ProductName__c}. Le minimum est 1 entier.`, 'error');
                return;
            }
            row.Quantity__c = Math.floor(qty); // S'assurer que c'est bien un entier

            // 2. Validation Date (>= Aujourd'hui)
            const deliveryDate = new Date(row.DesiredDeliveryDate__c);
            deliveryDate.setHours(0,0,0,0);
            if (deliveryDate < today) {
                this.showToast('Erreur Date', `La date de livraison pour ${row.ProductName__c} ne peut pas être dans le passé.`, 'error');
                return;
            }

            // 3. Validation Centre de Coût (OBLIGATOIRE)
            if (!row.CostCenter__c || String(row.CostCenter__c).trim() === '') {
                this.showToast('Action requise', `Veuillez sélectionner un Centre de Coût pour ${row.ProductName__c}.`, 'error');
                this.showCart(); // Rediriger vers le panier si pas déjà dessus
                return;
            }

            // 4. Validation Budget
            if (!row.Budget__c) {
                this.showToast('Erreur Budget', `Aucun budget trouvé pour ${row.ProductName__c} sur ce Centre de Coût.`, 'error');
                return;
            }
        }

        this.isLoading = true;
        try {
            await saveLines({ lines: this.rows, parentId: this.recordId });
            this.dispatchEvent(new ShowToastEvent({title:'Succès', message:'Lignes créées avec succès', variant:'success'}));
            
            // Recalculer les montants des lignes nouvellement créées
            // Note: Normalement les formules Salesforce se recalculent automatiquement,
            // mais cette méthode s'assure que HTAmount__c et TTCAmount__c sont bien à jour
            await new Promise(resolve => setTimeout(resolve, 1000)); // Attendre 1s pour que les lignes soient créées
            
            // VIDER LE PANIER APRÈS VALIDATION RÉUSSIE
            this.rows = [];
            
            this.isModalOpen = false;
            await notifyRecordUpdateAvailable([{recordId: this.recordId}]);
            window.dispatchEvent(new CustomEvent('linesAdded'));
        } catch (error) {
            this.showToast('Erreur', error.body?.message || 'Une erreur est survenue', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /*
    handleCCChange(event) {
        const index = event.target.dataset.index;
        const ccId = event.target.value;
        this.rows[index].CostCenter__c = ccId;

        if (ccId && this.rows[index].PurchaseFamilyCode__c) {
            getBudgetForLine({ costCenterId: ccId, familyCodeId: this.rows[index].PurchaseFamilyCode__c })
                .then(budgetId => { 
                    this.rows[index].Budget__c = budgetId;
                    this.rows = [...this.rows]; 
                });
        }
    } <--------------- a supprimer
   handleCCChange(event) {
        const index = event.target.dataset.index;
        const ccId = event.target.value;
        
        // Mise à jour réactive immédiate de la ligne
        const updatedRows = [...this.rows];
        updatedRows[index] = { ...updatedRows[index], CostCenter__c: ccId };
        this.rows = updatedRows;

        // Appel de la méthode Apex modifiée
        getBudgetForLine({ 
            costCenterId: ccId, // Peut être null maintenant
            familyCodeId: this.rows[index].PurchaseFamilyCode__c 
        })
        .then(budgetId => { 
            const finalRows = [...this.rows];
            finalRows[index] = { ...finalRows[index], Budget__c: budgetId };
            this.rows = finalRows;
            
            if (!budgetId) {
                this.showToast('Budget introuvable', 'Aucun budget configuré pour ce centre de coût et cette catégorie.', 'error');
            }
        })
        .catch(err => {
            console.error('Erreur Budget', err);
            this.showToast('Erreur', 'Impossible de vérifier le budget.', 'error');
        });
    }

    updateRow(event) {
        const index = event.target.dataset.index;
        const field = event.target.dataset.field;
        let value = event.target.value;

        if (field === 'Quantity__c') {
            let qty = parseInt(value);
            qty = Math.floor(qty);
            
            if (isNaN(qty) || qty <= 0) {
                this.showToast('Attention', 'La quantité doit être un nombre entier d\'au moins 1.', 'error');
                return;
            }
            value = qty;
        }
        
        // Mise à jour réactive
        const updatedRows = [...this.rows];
        updatedRows[index] = { ...updatedRows[index], [field]: value };
        this.rows = updatedRows;
    }

    removeFromCart(event) {
        const index = event.target.dataset.index;
        this.rows.splice(index, 1);
        this.rows = [...this.rows];
    }

    showToast(t, m, v) { this.dispatchEvent(new ShowToastEvent({title:t, message:m, variant:v})); }
} */
import { LightningElement, api, track } from 'lwc';
import getEconomatProducts from '@salesforce/apex/PurchasingLineController.getEconomatProducts';
import getInitialData from '@salesforce/apex/PurchasingLineController.getInitialData';
import getBudgetForLine from '@salesforce/apex/PurchasingLineController.getBudgetForLine';
import saveLines from '@salesforce/apex/PurchasingLineController.saveLines';
import getPurchasingLines from '@salesforce/apex/PurchasingLineController.getPurchasingLines';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';

const PAGE_SIZE = 8;

export default class AddLineModal extends LightningElement {
    @api recordId;
    @track isModalOpen = false;
    @track isLoading = false;
    @track currentView = 'catalog'; 
    @track catalogProducts = [];
    @track filteredProducts = []; 
    @track rows = []; 
    @track costCenterOptions = [];
    @track familyOptions = [];
    @track unitOptions = [];
    @track currentPage = 1;
    @track searchTerm = '';
    @track isSearching = false;
    @track productQuantities = {}; 
    @track existingLines = []; 

    // --- GETTERS ---
    get todayDate() { return new Date().toISOString().split('T')[0]; }
    get viewCatalog() { return this.currentView === 'catalog'; }
    get viewManual() { return this.currentView === 'manual'; }
    get viewCart() { return this.currentView === 'cart'; }
    get cartCount() { return this.rows.length; }

    get catalogTabClass() { return `nav-item ${this.currentView === 'catalog' ? 'active' : ''}`; }
    get manualTabClass() { return `nav-item ${this.currentView === 'manual' ? 'active' : ''}`; }
    get cartTabClass() { return `nav-item ${this.currentView === 'cart' ? 'active' : ''}`; }

    get enrichedRows() {
        return this.rows.map((row, index) => ({
            ...row,
            index: index,
            ccOptions: this.costCenterOptions.map(opt => ({
                ...opt,
                selected: String(opt.value) === String(row.CostCenter__c)
            })),
            minDate: this.todayDate
        }));
    }

    // --- NAVIGATION & INITIALISATION ---
    showCatalog() { this.currentView = 'catalog'; }
    showManualForm() { this.currentView = 'manual'; }
    showCart() { this.currentView = 'cart'; }

    openModal() {
        this.isModalOpen = true;
        this.currentView = 'catalog';
        this.loadInitialInfo();
        this.loadCatalog();
        this.loadExistingLines();
    }
    closeModal() { this.isModalOpen = false; }

    loadExistingLines() {
        getPurchasingLines({ purchaseOrderId: this.recordId })
            .then(res => { this.existingLines = res || []; })
            .catch(err => console.error('Error loading existing lines', err));
    }

    loadInitialInfo() {
        getInitialData({ purchaseOrderId: this.recordId }).then(res => {
            this.costCenterOptions = res.ccOptions || [];
            this.familyOptions = res.familyOptions || [];
            this.unitOptions = res.unitOptions || [];
        });
    }

    loadCatalog() {
        this.isSearching = true;
        getEconomatProducts({ searchTerm: '' })
            .then(res => {
                this.catalogProducts = res || [];
                this.filteredProducts = [...this.catalogProducts];
                const newQtys = { ...this.productQuantities };
                this.catalogProducts.forEach(p => { if (newQtys[p.Id] === undefined) newQtys[p.Id] = 1; });
                this.productQuantities = newQtys;
            })
            .finally(() => { this.isSearching = false; });
    }

    // --- CATALOGUE LOGIC ---
    handleSearch(event) {
        this.searchTerm = event.target.value.toLowerCase();
        this.currentPage = 1;
        this.filteredProducts = this.catalogProducts.filter(p => 
            (p.Name?.toLowerCase().includes(this.searchTerm)) || 
            (p.Marque__c?.toLowerCase().includes(this.searchTerm))
        );
    }

    get totalPages() { return Math.ceil(this.filteredProducts.length / PAGE_SIZE) || 1; }
    get pagedResults() {
        const start = (this.currentPage - 1) * PAGE_SIZE;
        return this.filteredProducts.slice(start, start + PAGE_SIZE);
    }

    get enrichedPagedResults() {
        return this.pagedResults.map(p => {
            const cartLines = this.rows.filter(r => String(r.Product__c) === String(p.Id));
            const poLines = this.existingLines.filter(r => String(r.Product__c) === String(p.Id));
            const totalQty = [...cartLines, ...poLines].reduce((sum, r) => sum + parseInt(r.Quantity__c || 0), 0);
            return {
                ...p,
                cartQuantity: totalQty,
                selectedQuantity: this.productQuantities[p.Id] || 1,
                displayPhoto: p.Photo_URL__c || 'https://img.icons8.com/fluency-systems-filled/96/question-mark.png' 
            };
        });
    }

    prevPage() { if (this.currentPage > 1) this.currentPage--; }
    nextPage() { if (this.currentPage < this.totalPages) this.currentPage++; }

    handleIncrement(event) {
        const id = event.currentTarget.dataset.id;
        this.productQuantities = { ...this.productQuantities, [id]: (this.productQuantities[id] || 1) + 1 };
    }
    handleDecrement(event) {
        const id = event.currentTarget.dataset.id;
        if (this.productQuantities[id] > 1) {
            this.productQuantities = { ...this.productQuantities, [id]: this.productQuantities[id] - 1 };
        }
    }

    // --- LOGIQUE DE FUSION CRITIQUE ---

    // Fonction universelle pour trouver un doublon
    findDuplicateIndex(newRow, currentIndex = -1) {
        return this.rows.findIndex((item, idx) => {
            if (idx === currentIndex) return false; // Ne pas se comparer à soi-même

            const isSameProduct = item.isManual 
                ? (item.ProductName__c?.toLowerCase().trim() === newRow.ProductName__c?.toLowerCase().trim())
                : (String(item.Product__c) === String(newRow.Product__c));
            
            const isSameDate = (item.DesiredDeliveryDate__c || '') === (newRow.DesiredDeliveryDate__c || '');
            const isSameCC = String(item.CostCenter__c || '') === String(newRow.CostCenter__c || '');

            return isSameProduct && isSameDate && isSameCC;
        });
    }

    handleAddToCart(event) {
        const prodId = event.currentTarget.dataset.id;
        const p = this.catalogProducts.find(item => String(item.Id) === String(prodId));
        const selectedQty = parseInt(this.productQuantities[prodId] || 1);
        
        const tempRow = {
            Product__c: prodId,
            DesiredDeliveryDate__c: this.todayDate,
            CostCenter__c: '', // Toujours vide à l'ajout
            isManual: false
        };

        const dupIdx = this.findDuplicateIndex(tempRow);

        if (dupIdx !== -1) {
            const updatedRows = [...this.rows];
            updatedRows[dupIdx].Quantity__c = parseInt(updatedRows[dupIdx].Quantity__c) + selectedQty;
            this.rows = updatedRows;
            this.showToast('Succès', 'Quantité mise à jour dans le panier', 'info');
        } else {
            const familyId = p.Catalog__r?.PurchaseFamilyCode__c;
            const newRow = {
                tempId: Date.now() + Math.random(),
                Product__c: p.Id,
                ProductName__c: p.Name,
                brand: p.Marque__c,
                img: p.Photo_URL__c || 'https://img.icons8.com/fluency-systems-filled/96/question-mark.png',
                Unit__c: p.Unit__c,
                Quantity__c: selectedQty,
                DesiredDeliveryDate__c: tempRow.DesiredDeliveryDate__c,
                CostCenter__c: '',
                PurchaseFamilyCode__c: familyId,
                isManual: false
            };
            this.rows = [...this.rows, newRow];
            this.refreshBudget(this.rows.length - 1);
            this.showToast('Succès', p.Name + ' ajouté au panier', 'success');
        }
        this.productQuantities = { ...this.productQuantities, [prodId]: 1 };
    }

    handleManualAddToCart() {
        const name = this.template.querySelector('[data-field="ProductName__c"]')?.value;
        const family = this.template.querySelector('.family-combo')?.value;
        const unit = this.template.querySelector('.unit-combo')?.value;
        const qty = parseInt(this.template.querySelector('[data-field="Quantity__c"]')?.value || 1);

        if(!name || !family || !unit) {
            this.showToast('Erreur', 'Nom, Famille et Unité obligatoires', 'error');
            return;
        }

        const tempRow = {
            ProductName__c: name,
            DesiredDeliveryDate__c: this.todayDate,
            CostCenter__c: '',
            isManual: true
        };

        const dupIdx = this.findDuplicateIndex(tempRow);

        if (dupIdx !== -1) {
            const updatedRows = [...this.rows];
            updatedRows[dupIdx].Quantity__c = parseInt(updatedRows[dupIdx].Quantity__c) + qty;
            this.rows = updatedRows;
            this.showToast('Succès', 'Ligne manuelle mise à jour', 'info');
        } else {
            const newRow = {
                tempId: 'man-' + Date.now(),
                ProductName__c: name,
                brand: this.template.querySelector('[data-field="brand"]')?.value || 'N/A',
                Unit__c: unit,
                img: 'https://img.icons8.com/fluency-systems-filled/96/question-mark.png',
                PurchaseFamilyCode__c: family,
                Quantity__c: qty,
                CostCenter__c: '',
                DesiredDeliveryDate__c: tempRow.DesiredDeliveryDate__c,
                isManual: true,
                UnitPriceHT__c: 1.0
            };
            this.rows = [...this.rows, newRow];
            this.refreshBudget(this.rows.length - 1);
            this.showToast('Succès', 'Produit manuel ajouté', 'success');
        }
        this.showCart();
    }

    handleCCChange(event) {
        const index = parseInt(event.target.dataset.index);
        const newCC = event.target.value;
        
        // 1. Créer une copie de la ligne avec le NOUVEAU CC
        const updatedRow = { ...this.rows[index], CostCenter__c: newCC };

        // 2. Vérifier si ce nouveau CC crée un doublon avec une AUTRE ligne
        const dupIdx = this.findDuplicateIndex(updatedRow, index);

        if (dupIdx !== -1) {
            // Fusionner
            const updatedRows = [...this.rows];
            updatedRows[dupIdx].Quantity__c = parseInt(updatedRows[dupIdx].Quantity__c) + parseInt(updatedRow.Quantity__c);
            
            // Supprimer la ligne actuelle (qui est devenue un doublon)
            updatedRows.splice(index, 1);
            
            this.rows = updatedRows;
            this.showToast('Fusion', 'Lignes regroupées sur le même Centre de Coût', 'info');
            this.refreshBudget(dupIdx > index ? dupIdx - 1 : dupIdx);
        } else {
            // Pas de doublon, on met juste à jour le CC
            const updatedRows = [...this.rows];
            updatedRows[index] = updatedRow;
            this.rows = updatedRows;
            this.refreshBudget(index);
        }
    }

    // --- HELPERS ---
    refreshBudget(index) {
        const row = this.rows[index];
        if (!row) return;
        getBudgetForLine({ costCenterId: row.CostCenter__c || null, familyCodeId: row.PurchaseFamilyCode__c })
            .then(budgetId => {
                const updated = [...this.rows];
                if (updated[index]) {
                    updated[index].Budget__c = budgetId;
                    this.rows = updated;
                }
            });
    }

    updateRow(event) {
        const index = event.target.dataset.index;
        const field = event.target.dataset.field;
        const value = event.target.value;
        const updated = [...this.rows];
        updated[index][field] = value;
        this.rows = updated;
    }

    removeFromCart(event) {
        const index = event.target.dataset.index;
        const updated = [...this.rows];
        updated.splice(index, 1);
        this.rows = updated;
    }

    // --- SAVE ---
    async handleSave() {
        if(this.rows.length === 0) return;
        for (const row of this.rows) {
            if (!row.CostCenter__c) {
                this.showToast('Erreur', `Sélectionnez un Centre de Coût pour ${row.ProductName__c}`, 'error');
                return;
            }
            if (!row.Budget__c) {
                this.showToast('Erreur Budget', `Aucun budget pour ${row.ProductName__c}`, 'error');
                return;
            }
        }

        this.isLoading = true;
        try {
            await saveLines({ lines: this.rows, parentId: this.recordId });
            this.showToast('Succès', 'Lignes enregistrées', 'success');
            this.rows = [];
            this.isModalOpen = false;
            await notifyRecordUpdateAvailable([{recordId: this.recordId}]);
            window.dispatchEvent(new CustomEvent('linesAdded'));
        } catch (error) {
            this.showToast('Erreur', error.body?.message || 'Erreur technique', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(t, m, v) { this.dispatchEvent(new ShowToastEvent({title:t, message:m, variant:v})); }
}