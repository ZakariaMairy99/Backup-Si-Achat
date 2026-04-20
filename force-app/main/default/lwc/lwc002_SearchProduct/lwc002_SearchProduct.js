/**
* @author ANISS MBARKI
* @date Création 30/06/2020
* @date Modification
* @description lwc qui s'occupe de la selection et l'ajout des articles avec catalogue
*/

import { LightningElement, track, api, wire } from 'lwc';
import searchSuppliersUsingFilters from '@salesforce/apex/SearchProductController.searchSuppliersUsingFilters';
import searchProductsUsingFiltersByOffset from '@salesforce/apex/SearchProductController.searchProductsUsingFiltersByOffset';
import addProductsToPurchaseOrder from '@salesforce/apex/SearchProductController.addProductsToPurchaseOrder';
import countSearchProducts from '@salesforce/apex/SearchProductController.countSearchProducts';
import getCostCenters from '@salesforce/apex/SearchProductController.getCostCenters';
import getDeliveryPlaces from '@salesforce/apex/SearchProductController.getDeliveryPlaces';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
const PO_STATUS_FIELD = 'PurchaseOrder__c.Status__c'; 

export default class Lwc002_SearchProduct extends LightningElement {

    @api EntityId;
    @api PurchaseOrderId;
    @api PoCurrencyCode;
    @api PoCurrencyLabel;

    @track costCenterOptions = [];
    @track deliveryPlaceOptions = [];
    @track isLoadingPicklists = false;

    @track showLoadingSpinner = false;
    @track showModal = false;
    @track searchProductKeyword = '';
    @track searchCatalogKeyword = '';
    @track searchSupplierId = '';
    @track suppliersList = [];
    @track TotalNumberOfRecord;
    @track data = [];
    @track draftValues = [];
    @track errors = [];
    @track preSelectedRows = [];
    @track globalSelectedItems = [];
    @track localSelectedItems = [];
    @track toggleValue = false;

    @track errorData = [];
    @track isError = false;

    @api pageSize = 8;
    @track showPagination = false;
    @track nbrTotal;
    @track currentPage;
    @track fromRecord = 0;
    @track toRecord;
    @track columns;

    @track Message = false;

    @track qtyById = {};

    poStatus;

    ALLOWED_STATUSES = new Set([
        'En cours de création'
    ]);

    @wire(getRecord, { recordId: '$PurchaseOrderId', fields: [PO_STATUS_FIELD] })
    wiredPurchaseOrder({ data, error }) {
        if (data) {
            const fieldApi = PO_STATUS_FIELD.split('.').pop(); 
            this.poStatus = data.fields?.[fieldApi]?.value || null;
        } else if (error) {
            this.poStatus = null;
        }
    }

    _rowDeactivateTimer;

    activateCartRow(event) {
        const card = event.currentTarget?.closest('.cart-card-v3');
        if (!card) return;

        this.template.querySelectorAll('.cart-card-v3.row-active')
            .forEach(el => el.classList.remove('row-active'));

        card.classList.add('row-active');
    }

    deactivateCartRow(event) {
        const card = event.currentTarget?.closest('.cart-card-v3');
        if (!card) return;

        window.clearTimeout(this._rowDeactivateTimer);
        this._rowDeactivateTimer = window.setTimeout(() => {
            card.classList.remove('row-active');
        }, 250);
    }


    get hasCartItems() {
        return this.cartItemCount > 0;
    }

    get cartAriaLabel() {
        return `Panier: ${this.cartItemCount} article(s)`;
    }

    get cartItemCount() {
        return Array.isArray(this.globalSelectedItems) ? this.globalSelectedItems.length : 0;
    }
    get cartButtonLabel() {
        return `Voir le panier (${this.cartItemCount})`;
    }
    get isCatalogView() {
        return this.toggleValue === false;
    }
    get isCartView() {
        return this.toggleValue === true;
    }
    get showResults() {
        return !this.showLoadingSpinner && !this.Message;
    }
    get showPaginationBlock() {
        return this.showPagination && !this.showLoadingSpinner && !this.Message;
    }
    get showOpenCatalogueButton() {
        const hasProducts = (Number(this.nbrTotal) || 0) > 0;
        const statusAllowed = this.ALLOWED_STATUSES.has(this.poStatus);
        return hasProducts && statusAllowed;
    }



    connectedCallback() {
        this.columns = [
            { label: 'Nom produit', fieldName: 'ProductURL', type: 'url', typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' } },
            { label: 'Prix unitaire', fieldName: 'UnitPrice', type: 'text' },
            { label: 'Nom catalogue', fieldName: 'CatalogNameURL', type: 'url', typeAttributes: { label: { fieldName: 'CatalogName' }, target: '_blank' } },
            { label: 'Nom fournisseur', fieldName: 'SupplierNameURL', type: 'url', typeAttributes: { label: { fieldName: 'SupplierName' }, target: '_blank' } },
            { label: 'Quantité', fieldName: 'Quantity', type: 'number', editable: true, typeAttributes: { required: true } },
            {
                label: 'Centre de coût', fieldName: 'CostCenterId', type: 'lookup', initialWidth: 300, typeAttributes: {
                    placeholder: 'choisir un centre',
                    uniqueId: { fieldName: 'Id' },
                    object: "CostCenter__c",
                    valueId: { fieldName: 'CostCenterId' },
                    icon: "standard:account",
                    label: "CostCenter__c",
                    displayFields: "Name",
                    displayFormat: "Name",
                    filters: " Entite__c =\'" + this.EntityId + "\'",
                    isSelected: false
                }
            },
            { label: 'Date de livraison', fieldName: 'DesiredDeliveryDate', type: 'date-local', editable: true, typeAttributes: { required: true } },
            {
                label: 'Lieu de livraison', fieldName: 'DeliveryPlaceId', type: 'lookup', initialWidth: 300, typeAttributes: {
                    placeholder: 'choisir une adresse',
                    uniqueId: { fieldName: 'Id' },
                    object: "Address__c",
                    valueId: { fieldName: 'DeliveryPlaceId' },
                    icon: "standard:account",
                    label: "Address__c",
                    displayFields: "Name",
                    displayFormat: "Name",
                    filters: "Entity__c =\'" + this.EntityId + "\'",
                    isSelected: false
                }
            }
        ];
    }

    @wire(getCostCenters, { entityId: '$EntityId' })
    wiredCostCenters({ data, error }) {
        if (data) {
            this.costCenterOptions = [
                { label: '— Choisir un centre —', value: '' },
                ...data.map(r => ({ label: r.Name, value: r.Id }))
            ];
        } else if (error) {
            this.costCenterOptions = [{ label: '— Choisir un centre —', value: '' }];
            // optionnel: console.log(error);
        }
    }

    @wire(getDeliveryPlaces, { entityId: '$EntityId' })
    wiredDeliveryPlaces({ data, error }) {
        if (data) {
            this.deliveryPlaceOptions = [
                { label: '— Choisir une adresse —', value: '' },
                ...data.map(r => ({ label: r.Name, value: r.Id }))
            ];
        } else if (error) {
            this.deliveryPlaceOptions = [{ label: '— Choisir une adresse —', value: '' }];
            // optionnel: console.log(error);
        }
    }


    @wire(countSearchProducts, { entityId: '$EntityId', currencyCode: '$PoCurrencyCode', productName: '$searchProductKeyword', catalogName: '$searchCatalogKeyword', supplierId: '$searchSupplierId' })
    getCount({ error, data }) {
        if (this.searchProductKeyword != null) {
            if (this.toggleValue) {
                // nothing
            } else {
                if (data) {
                    this.nbrTotal = data;
                    this.showPagination = true;
                } else {
                    this.showPagination = false;
                }
            }
        }
    }


    isInCart(productId) {
        return Array.isArray(this.globalSelectedItems) && this.globalSelectedItems.some(i => i.Id === productId);
    }

    computeCardClass(inCart) {
        return `slds-card slds-m-bottom_medium ecommerce-card ${inCart ? 'is-in-cart' : ''}`;
    }

    syncInCartFlags() {
        const cartIds = new Set((this.globalSelectedItems || []).map(x => x.Id));
        this.data = (this.data || []).map(row => {
            const inCart = cartIds.has(row.Id);
            return { ...row, inCart, cardClass: this.computeCardClass(inCart) };
        });
    }

    @wire(searchSuppliersUsingFilters, { entityId: '$EntityId', currencyCode: '$PoCurrencyCode', productName: '$searchProductKeyword', catalogName: '$searchCatalogKeyword' })
    getSuppliersUsingFilters({ error, data }) {
        if (this.searchProductKeyword != null) {
            let options = [];
            options.push({ value: '', label: 'choisissez un...' });
            if (typeof data !== 'undefined' && data.length > 0) {
                for (let i = 0; i < data.length; i++) {
                    options.push({ value: data[i].Id, label: data[i].Name });
                }
            }
            this.suppliersList = options;
        }
    }

    @wire(searchProductsUsingFiltersByOffset, { entityId: '$EntityId', currencyCode: '$PoCurrencyCode', productName: '$searchProductKeyword', catalogName: '$searchCatalogKeyword', supplierId: '$searchSupplierId', v_Offset: '$fromRecord', v_pagesize: '$pageSize' })
    SearchHelper({ error, data }) {
        if (this.searchProductKeyword != null) {
            this.showLoadingSpinner = true;

            if (this.toggleValue) {
                let dataSearched = this.paginationWhenToggleIsActivated();
                this.Message = (dataSearched.length == 0);

                this.preSelectedRows = [];
                setTimeout(() => {
                    this.data = dataSearched;
                    let localData = [];
                    for (let i = 0; i < dataSearched.length; i++) {
                        if (this.isExistInSelectedRowsTable(dataSearched[i], this.globalSelectedItems)) {
                            localData.push(dataSearched[i]);
                        }
                    }
                    this.localSelectedItems = localData;
                    this.preSelectedItems();
                    if (this.isError === true) {
                        this.triggerError(this.errorData);
                        this.isError = false;
                        this.errorData = [];
                    }
                }, 2);

            } else {
                if (typeof data !== 'undefined' && data.length >= 0) {
                    this.Message = (data.length == 0);
                    this.setValues(data);
                }
            }

            this.showLoadingSpinner = false;
        }
    }

    paginationWhenToggleIsActivated() {
        let dataSearched = [];
        for (let i = 0; i < this.globalSelectedItems.length; i++) {
            if (this.globalSelectedItems[i].Name.toLowerCase().indexOf(this.searchProductKeyword.toLowerCase()) !== -1
                && this.globalSelectedItems[i].CatalogName.toLowerCase().indexOf(this.searchCatalogKeyword.toLowerCase()) !== -1
                && (this.globalSelectedItems[i].Supplier__r.Id == this.searchSupplierId || this.searchSupplierId == '')) {
                dataSearched.push(this.globalSelectedItems[i]);
            }
        }

        let result = [];
        for (let i = this.fromRecord; i < this.fromRecord + this.pageSize && i < dataSearched.length; i++) {
            result.push(dataSearched[i]);
        }

        if (dataSearched.length > 0) {
            this.nbrTotal = dataSearched.length;
            this.showPagination = true;
        } else {
            this.showPagination = false;
        }
        return result;
    }

    handleImgError(event) {
        const productId = event.target.dataset.productId;
        this.data = (this.data || []).map(row => {
            if (row.Id === productId) {
                return { ...row, hasPhoto: false };
            }
            return row;
        });
    }

    handlePageChange(event) {
        this.localSelectedItems = [];
        var paginationInfo = event.detail.data;
        this.currentPage = paginationInfo['currPage'];
        this.fromRecord = paginationInfo['from'] - 1;
        this.toRecord = paginationInfo['to'];
    }

    setValues(dataResult) {
        if (typeof dataResult !== 'undefined' && dataResult.length > 0) {
            this.TotalNumberOfRecord = dataResult.length;

            let results = dataResult.map(row => {
                let SupplierName1, SupplierNameURL1;
                if (row.Supplier__r) {
                    SupplierName1 = row.Supplier__r.Name;
                    SupplierNameURL1 = '/lightning/r/Product__c/' + row.Supplier__c + '/view';
                } else {
                    SupplierName1 = '';
                    SupplierNameURL1 = '';
                }

                let CatalogName1, CatalogNameURL1;
                if (row.Catalog__r) {
                    CatalogName1 = row.Catalog__r.Title__c;
                    CatalogNameURL1 = '/lightning/r/Product__c/' + row.Catalog__c + '/view';
                } else {
                    CatalogName1 = '';
                    CatalogNameURL1 = '';
                }

                const inCart = this.isInCart(row.Id);

                return {
                    ...row,
                    UnitPrice: row.Price__c,
                    ProductURL: '/lightning/r/Product__c/' + row.Id + '/view',
                    Quantity: (this.qtyById[row.Id] ? this.qtyById[row.Id] : 1),
                    CostCenterId: '',
                    SupplierName: SupplierName1,
                    SupplierNameURL: SupplierNameURL1,
                    CatalogName: CatalogName1,
                    CatalogNameURL: CatalogNameURL1,
                    DesiredDeliveryDate: '',
                    DeliveryPlaceId: '',
                    PhotoUrl: row.Photo_URL__c,
                    hasPhoto: !!row.Photo_URL__c,
                    inCart,
                    cardClass: this.computeCardClass(inCart),
                };
            });

            if (!Array.isArray(results)) results = [];

            this.preSelectedRows = [];
            setTimeout(() => {
                this.data = this.handleDataToDispaly(results);
                this.syncInCartFlags(); 
                let localData = [];
                for (let i = 0; i < this.data.length; i++) {
                    if (this.isExistInSelectedRowsTable(this.data[i], this.globalSelectedItems)) {
                        localData.push(this.data[i]);
                    }
                }
                this.localSelectedItems = localData;
                this.preSelectedItems();
            }, 2);

        } else {
            this.TotalNumberOfRecord = 0;
            this.localSelectedItems = [];
            this.preSelectedRows = [];
            setTimeout(() => {
                this.data = [];
            }, 2);
        }
    }

    setQty(productId, qty) {
        const safeQty = (Number.isFinite(qty) && qty > 0) ? qty : 1;

        this.qtyById = { ...this.qtyById, [productId]: safeQty };

        const newData = (this.data || []).map(row => {
            if (row.Id === productId) {
                const inCart = !!row.inCart;
                return { ...row, Quantity: safeQty, cardClass: this.computeCardClass(inCart) };
            }
            return row;
        });
        this.data = newData;
    }


    incrementQty(event) {
        const productId = event.currentTarget.dataset.productId;
        const current = this.qtyById[productId] ?? (this.data.find(r => r.Id === productId)?.Quantity ?? 1);
        this.setQty(productId, Number(current) + 1);
    }

    decrementQty(event) {
        const productId = event.currentTarget.dataset.productId;
        const current = this.qtyById[productId] ?? (this.data.find(r => r.Id === productId)?.Quantity ?? 1);
        this.setQty(productId, Math.max(1, Number(current) - 1));
    }

    handleDataToDispaly(results) {
        for (let i = 0; i < results.length; i++) {
            for (let j = 0; j < this.globalSelectedItems.length; j++) {
                if (results[i]['Id'] == this.globalSelectedItems[j]['Id']) {
                    results[i].Quantity = this.globalSelectedItems[j].Quantity;
                    results[i].CostCenterId = this.globalSelectedItems[j].CostCenterId;
                    results[i].DesiredDeliveryDate = this.globalSelectedItems[j].DesiredDeliveryDate;
                    results[i].DeliveryPlaceId = this.globalSelectedItems[j].DeliveryPlaceId;
                    break;
                }
            }
        }
        return results;
    }

    openModal() {
        this.showModal = true;
    }

    closeModel() {
        this.clearAll();
        this.showModal = false;
    }

    searchProduct(event) {
        this.showPagination = false;
        this.fromRecord = 0;
        this.searchProductKeyword = event.detail.value;
    }

    searchCatalog(event) {
        this.showPagination = false;
        this.fromRecord = 0;
        this.searchCatalogKeyword = event.detail.value;
    }

    searchSupplier(event) {
        this.showPagination = false;
        this.fromRecord = 0;
        this.searchSupplierId = event.detail.value;
    }

    handleQuantityChange(event) {
        const productId = event.target.dataset.productId;
        const qty = Number(event.detail.value);
        this.setQty(productId, qty);
    }

    addToCart(event) {
        const productId = event.currentTarget.dataset.productId;
        const item = (this.data || []).find(r => r.Id === productId);
        if (!item) return;

        const qty = this.qtyById[productId] || item.Quantity || 1;
        const idx = (this.globalSelectedItems || []).findIndex(r => r.Id === productId);

        if (idx >= 0) {
            const existing = this.globalSelectedItems[idx];
            const updated = {
                ...existing,
                ...item,
                Quantity: qty,
                CostCenterId: existing.CostCenterId,
                DesiredDeliveryDate: existing.DesiredDeliveryDate,
                DeliveryPlaceId: existing.DeliveryPlaceId
            };
            const copy = [...this.globalSelectedItems];
            copy[idx] = updated;
            this.globalSelectedItems = copy;
        } else {
            this.globalSelectedItems = [...this.globalSelectedItems, { ...item, Quantity: qty }];
        }

        this.syncInCartFlags(); 

        this.dispatchEvent(new ShowToastEvent({
            title: 'Panier',
            message: 'Article ajouté au panier.',
            variant: 'success'
        }));
    }
    viewCart() {
        let toggle = this.template.querySelectorAll('[data-id="toggleId"]');
        for (let i = 0; i < toggle.length; i++) {
            toggle[i].checked = true;
        }

        this.toggleValue = true;
        this.showPagination = false;
        this.searchProductKeyword = null;
        setTimeout(() => {
            this.searchProductKeyword = '';
            this.searchCatalogKeyword = '';
            this.searchSupplierId = '';
            this.fromRecord = 0;
        }, 1);
    }

    incrementCartQty(event) {
        const productId = this.getProductIdFromEvent(event);
        if (!productId) return;

        const current = this.qtyById[productId] ?? (this.globalSelectedItems.find(i => i.Id === productId)?.Quantity ?? 1);
        const next = Number(current) + 1;

        this.qtyById = { ...this.qtyById, [productId]: next };
        this.patchCartItem(productId, { Quantity: next });
    }

    decrementCartQty(event) {
        const productId = this.getProductIdFromEvent(event);
        if (!productId) return;

        const current = this.qtyById[productId] ?? (this.globalSelectedItems.find(i => i.Id === productId)?.Quantity ?? 1);
        const next = Math.max(1, Number(current) - 1);

        this.qtyById = { ...this.qtyById, [productId]: next };
        this.patchCartItem(productId, { Quantity: next });
    }



    backToCatalog() {
        let toggle = this.template.querySelectorAll('[data-id="toggleId"]');
        for (let i = 0; i < toggle.length; i++) {
            toggle[i].checked = false;
        }

        this.toggleValue = false;
        this.showPagination = false;
        this.searchProductKeyword = null;
        setTimeout(() => {
            this.searchProductKeyword = '';
            this.searchCatalogKeyword = '';
            this.searchSupplierId = '';
            this.fromRecord = 0;
        }, 1);
    }

    getToggleButtonValue(event) {
        if (event.target.checked == true) {
            this.toggleValue = true;
            this.showPagination = false;
            this.searchProductKeyword = null;
            setTimeout(() => {
                this.searchProductKeyword = '';
                this.searchCatalogKeyword = '';
                this.searchSupplierId = '';
                this.fromRecord = 0;
            }, 1);

        } else {
            this.toggleValue = false;
            this.showPagination = false;
            this.searchProductKeyword = null;
            setTimeout(() => {
                this.searchProductKeyword = '';
                this.searchCatalogKeyword = '';
                this.searchSupplierId = '';
                this.fromRecord = 0;
            }, 1);
        }
    }

    preSelectedItems() {
        let rows = [];
        for (let i = 0; i < this.globalSelectedItems.length; i++) {
            if (this.isExistInSelectedRowsTable(this.globalSelectedItems[i], this.data)) {
                rows.push(this.globalSelectedItems[i]['Id']);
            }
        }
        this.preSelectedRows = (rows.length > 0) ? rows : [];
    }

    dateToStringConv(date) {
        return date.getDate() + '/' + (date.getMonth() + 1) + "/" + date.getFullYear();
    }

    submitDetails(event) {
        if (Array.isArray(this.globalSelectedItems) && this.globalSelectedItems.length > 0) {
            this.errors = [];
            let errorLines = [];

            for (let i = 0; i < this.globalSelectedItems.length; i++) {
                if (this.globalSelectedItems[i].Quantity == '' || this.globalSelectedItems[i].CostCenterId == '' ||
                    this.globalSelectedItems[i].DesiredDeliveryDate == '' || this.globalSelectedItems[i].DeliveryPlaceId == '') {

                    var fieldsError = [];
                    if (this.globalSelectedItems[i].Quantity == '') fieldsError.push('Quantity');
                    if (this.globalSelectedItems[i].CostCenterId == '') fieldsError.push('CostCenterId');
                    if (this.globalSelectedItems[i].DesiredDeliveryDate == '') fieldsError.push('DesiredDeliveryDate');
                    if (this.globalSelectedItems[i].DeliveryPlaceId == '') fieldsError.push('DeliveryPlaceId');

                    let obj = {};
                    let objItem = {};
                    let key = this.globalSelectedItems[i].Id;
                    obj[key] = {
                        title: 'On a trouvé qlq erreurs.',
                        messages: ['entrer une valeur!'],
                        fieldNames: fieldsError
                    };
                    objItem["id"] = key;
                    objItem["content"] = obj[key];
                    errorLines.push(objItem);
                }
            }

            if (Array.isArray(errorLines) && errorLines.length > 0) {
                let toggle = this.template.querySelectorAll('[data-id="toggleId"]');
                for (let i = 0; i < toggle.length; i++) {
                    toggle[i].checked = true;
                }

                this.toggleValue = true;
                this.showPagination = false;
                this.searchProductKeyword = null;
                setTimeout(() => {
                    this.errorData = errorLines;
                    this.searchProductKeyword = '';
                    this.searchCatalogKeyword = '';
                    this.searchSupplierId = '';
                    this.fromRecord = 0;
                    this.isError = true;
                }, 1);

                setTimeout(() => {
                    this.triggerError(errorLines);
                }, 2);

            } else {
                this.showLoadingSpinner = true;

                let dataToSend = [];
                for (let i = 0; i < this.globalSelectedItems.length; i++) {
                    let obj = {};
                    obj['ProductId'] = this.globalSelectedItems[i].Id;
                    obj['Quantity'] = this.globalSelectedItems[i].Quantity;
                    obj['CostCenterId'] = this.globalSelectedItems[i].CostCenterId;
                    let dateDesiredDelivery = new Date(this.globalSelectedItems[i].DesiredDeliveryDate);
                    obj['DesiredDeliveryDate'] = this.dateToStringConv(dateDesiredDelivery);
                    obj['DeliveryPlaceId'] = this.globalSelectedItems[i].DeliveryPlaceId;
                    if (this.globalSelectedItems[i].Catalog__r) {
                        obj['PurchaseFamilyCodeId'] = this.globalSelectedItems[i].Catalog__r.PurchaseFamilyCode__c;
                    } else {
                        obj['PurchaseFamilyCodeId'] = null;
                    }
                    dataToSend.push(obj);
                }

                addProductsToPurchaseOrder({ entityId: this.EntityId, purchaseOrderId: this.PurchaseOrderId, selectedItems: dataToSend })
                    .then(result => {
                        this.showLoadingSpinner = false;

                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Success!!',
                            message: 'Les articles sélectionnés ont été ajoutés avec succès!',
                            variant: 'success'
                        }));

                        this.closeModel();
                        window.location.reload();
                    })
                    .catch(error => {
                        this.showLoadingSpinner = false;
                        let msgError = 'Unknown error';
                        if (Array.isArray(error.body)) {
                            msgError = error.body.map(e => e.message).join(', ');
                        } else if (error?.body?.message && typeof error.body.message === 'string') {
                            msgError = error.body.message;
                        }
                        this.dispatchEvent(new ShowToastEvent({
                            mode: 'sticky',
                            title: 'Erreur!!',
                            message: msgError,
                            variant: 'error'
                        }));
                    });
            }

        } else {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'vous n\'avez sélectionné aucun article !',
                    message: '',
                    variant: 'error'
                })
            );
        }
    }

    triggerError(rows) {
        var rowsTable = {};
        for (let i = 0; i < rows.length; i++) {
            rowsTable[rows[i]["id"]] = rows[i]["content"];
        }

        this.errors = {
            rows: rowsTable,
            table: {
                title: 'Votre entrée ne peut pas être enregistrée. Corrigez les erreurs et réessayez.',
                messages: ['Corrigez les erreurs et réessayez']
            }
        };
    }

    handleSelection(event) {
        event.stopPropagation();
        let dataRecieved = event.detail.data;
        let updatedItem = { Id: dataRecieved.key, selectedId: dataRecieved.selectedId, objName: dataRecieved.objName, applyForAll: dataRecieved.applyForAll };
        this.updateDataValues(updatedItem);
    }

    handleCellChange(event) {
        var lines = event.detail.draftValues;
        for (let i = 0; i < this.data.length; i++) {
            for (let j = 0; j < lines.length; j++) {
                if (this.data[i].Id == lines[j].Id) {
                    if (lines[j].Quantity) {
                        this.data[i].Quantity = lines[j].Quantity;
                        this.qtyById = { ...this.qtyById, [this.data[i].Id]: lines[j].Quantity };
                    }
                    if (lines[j].DesiredDeliveryDate) {
                        this.data[i].DesiredDeliveryDate = lines[j].DesiredDeliveryDate;
                    }
                    break;
                }
            }
        }
        this.draftValues = [];
        this.refreshGlobalSelectedItems(this.data);
        this.refreshLocalSelectedItems(this.data);
        this.syncInCartFlags(); 
    }

    handleSave(event) {
        var lines = event.detail.draftValues;
        for (let i = 0; i < this.data.length; i++) {
            for (let j = 0; j < lines.length; j++) {
                if (this.data[i].Id == lines[j].Id) {
                    if (lines[j].Quantity) {
                        this.data[i].Quantity = lines[j].Quantity;
                        this.qtyById = { ...this.qtyById, [this.data[i].Id]: lines[j].Quantity };
                    }
                    if (lines[j].DesiredDeliveryDate) {
                        this.data[i].DesiredDeliveryDate = lines[j].DesiredDeliveryDate;
                    }
                    break;
                }
            }
        }
        this.draftValues = [];
        this.refreshGlobalSelectedItems(this.data);
        this.refreshLocalSelectedItems(this.data);
        this.syncInCartFlags(); 
    }

    refreshGlobalSelectedItems(results) {
        for (let i = 0; i < this.globalSelectedItems.length; i++) {
            for (let j = 0; j < results.length; j++) {
                if (this.globalSelectedItems[i]['Id'] == results[j]['Id']) {
                    this.globalSelectedItems[i].Quantity = results[j].Quantity;
                    this.globalSelectedItems[i].CostCenterId = results[j].CostCenterId;
                    this.globalSelectedItems[i].DesiredDeliveryDate = results[j].DesiredDeliveryDate;
                    this.globalSelectedItems[i].DeliveryPlaceId = results[j].DeliveryPlaceId;
                    break;
                }
            }
        }
    }

    refreshLocalSelectedItems(results) {
        for (let i = 0; i < this.localSelectedItems.length; i++) {
            for (let j = 0; j < results.length; j++) {
                if (this.localSelectedItems[i]['Id'] == results[j]['Id']) {
                    this.localSelectedItems[i].Quantity = results[j].Quantity;
                    this.localSelectedItems[i].CostCenterId = results[j].CostCenterId;
                    this.localSelectedItems[i].DesiredDeliveryDate = results[j].DesiredDeliveryDate;
                    this.localSelectedItems[i].DeliveryPlaceId = results[j].DeliveryPlaceId;
                    break;
                }
            }
        }
    }

    handleCancel(event) {
        this.draftValues = [];
    }

    getSelectedName(event) {
        let selectedRowsData = event.detail.selectedRows;

        if (selectedRowsData.length == 0) {
            let newGlobalData = [];
            for (let i = 0; i < this.globalSelectedItems.length; i++) {
                if (!this.isExistInSelectedRowsTable(this.globalSelectedItems[i], this.localSelectedItems)) {
                    newGlobalData.push(this.globalSelectedItems[i]);
                }
            }
            this.globalSelectedItems = newGlobalData;

            if (this.toggleValue == true && this.Message == false) {
                this.preSelectedRows = [];
                setTimeout(() => {
                    this.showPagination = false;
                    this.data = [];
                    this.searchProductKeyword = null;
                    setTimeout(() => {
                        this.searchProductKeyword = '';
                        this.searchCatalogKeyword = '';
                        this.searchSupplierId = '';
                        this.fromRecord = 0;
                        return;
                    }, 1);
                }, 2);
            }
        } else {
            for (let i = 0; i < selectedRowsData.length; i++) {
                if (!this.isExistInSelectedRowsTable(selectedRowsData[i], this.globalSelectedItems)) {
                    this.globalSelectedItems.push(selectedRowsData[i]);
                }
            }

            for (let i = 0; i < this.localSelectedItems.length; i++) {
                if (!this.isExistInSelectedRowsTable(this.localSelectedItems[i], selectedRowsData)) {
                    let newGlobalData = [];
                    for (let j = 0; j < this.globalSelectedItems.length; j++) {
                        if (this.globalSelectedItems[j]['Id'] != this.localSelectedItems[i]['Id']) {
                            newGlobalData.push(this.globalSelectedItems[j]);
                        }
                    }
                    this.globalSelectedItems = newGlobalData;

                    if (this.toggleValue == true) {
                        this.preSelectedRows = [];
                        setTimeout(() => {
                            this.data = this.paginationWhenToggleIsActivated();
                            this.Message = (this.data.length == 0);
                            this.preSelectedItems();
                        }, 2);
                    }
                }
            }
        }

        this.localSelectedItems = selectedRowsData;

        this.syncInCartFlags();
    }

    isExistInSelectedRowsTable(row, dataRows) {
        for (let i = 0; i < dataRows.length; i++) {
            if (dataRows[i]['Id'] == row['Id']) return true;
        }
        return false;
    }

    updateDataValues(updateItem) {
        if (updateItem.applyForAll == true && this.localSelectedItems.length > 1) {
            for (let k = 0; k < this.localSelectedItems.length; k++) {
                if (this.localSelectedItems[k].Id == updateItem.Id) {
                    for (let i = 0; i < this.data.length; i++) {
                        for (let j = 0; j < this.localSelectedItems.length; j++) {
                            if (this.data[i]['Id'] == this.localSelectedItems[j]['Id']) {
                                if (updateItem['objName'] == 'Address__c') {
                                    this.data[i].DeliveryPlaceId = updateItem['selectedId'];
                                }
                                if (updateItem['objName'] == 'CostCenter__c') {
                                    this.data[i].CostCenterId = updateItem['selectedId'];
                                }
                                break;
                            }
                        }
                    }

                    let resultData = [];
                    this.preSelectedRows = [];

                    for (let i = 0; i < this.data.length; i++) {
                        resultData.push(this.data[i]);
                    }
                    setTimeout(() => {
                        this.data = [];
                        setTimeout(() => {
                            this.data = resultData;
                            this.preSelectedItems();
                            this.refreshGlobalSelectedItems(this.data);
                            this.refreshLocalSelectedItems(this.data);
                            this.syncInCartFlags(); // ✅
                            return;
                        }, 1);
                    }, 2);
                }
            }
        }

        for (let i = 0; i < this.data.length; i++) {
            if (this.data[i].Id == updateItem.Id) {
                if (updateItem['objName'] == 'Address__c') this.data[i].DeliveryPlaceId = updateItem['selectedId'];
                if (updateItem['objName'] == 'CostCenter__c') this.data[i].CostCenterId = updateItem['selectedId'];
                break;
            }
        }

        this.refreshGlobalSelectedItems(this.data);
        this.refreshLocalSelectedItems(this.data);
        this.syncInCartFlags(); 
    }

    clearAll() {
        this.suppliersList = [];
        this.localSelectedItems = [];
        this.globalSelectedItems = [];
        this.preSelectedRows = [];
        this.draftValues = [];
        this.errors = [];
        this.errorData = [];
        this.toggleValue = false;
        this.isError = false;

        this.qtyById = {};

        this.searchProductKeyword = null;
        setTimeout(() => {
            this.searchProductKeyword = '';
            this.searchCatalogKeyword = '';
            this.searchSupplierId = '';
            this.fromRecord = 0;
        }, 1);
    }

    patchCartItem(productId, patch) {
    // IMPORTANT: immutabilité
    this.globalSelectedItems = (this.globalSelectedItems || []).map(it =>
        it.Id === productId ? { ...it, ...patch } : it
    );

    // si tu utilises aussi this.data ailleurs
    this.data = (this.data || []).map(it =>
        it.Id === productId ? { ...it, ...patch } : it
    );
}

getProductIdFromEvent(event) {
    // ✅ base components safe
    return event.currentTarget?.dataset?.productId || event.target?.dataset?.productId;
}

getValueFromEvent(event) {
    // ✅ combobox = detail.value / native input = target.value
    return event.detail?.value ?? event.target?.value ?? '';
}

handleCartQtyChange(event) {
    const productId = this.getProductIdFromEvent(event);
    if (!productId) return;

    const raw = this.getValueFromEvent(event);
    const qty = Math.max(1, Number(raw || 1));

    this.qtyById = { ...this.qtyById, [productId]: qty };
    this.patchCartItem(productId, { Quantity: qty });
}

handleCartCostCenterChange(event) {
    const productId = this.getProductIdFromEvent(event);
    if (!productId) return;

    const value = this.getValueFromEvent(event);
    this.patchCartItem(productId, { CostCenterId: value });
}

handleCartDateChange(event) {
    const productId = this.getProductIdFromEvent(event);
    if (!productId) return;

    const value = this.getValueFromEvent(event);
    this.patchCartItem(productId, { DesiredDeliveryDate: value });
}

handleCartDeliveryPlaceChange(event) {
    const productId = this.getProductIdFromEvent(event);
    if (!productId) return;

    const value = this.getValueFromEvent(event);
    this.patchCartItem(productId, { DeliveryPlaceId: value });
}

removeFromCart(event) {
    const productId = this.getProductIdFromEvent(event);
    if (!productId) return;

    this.globalSelectedItems = (this.globalSelectedItems || []).filter(it => it.Id !== productId);
    this.syncInCartFlags(); // pour enlever le badge "inCart" sur les cards
}

}