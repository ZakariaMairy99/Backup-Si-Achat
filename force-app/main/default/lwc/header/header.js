import { LightningElement, api } from 'lwc';

export default class Header extends LightningElement {
    @api pageTitle;
    @api supplier;

    get supplierInitials() {
        return this.supplier && this.supplier.name ? this.supplier.name.charAt(0) : '';
    }
}