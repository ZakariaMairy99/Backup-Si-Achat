import { LightningElement, api } from 'lwc';

export default class OpenCatalogButton extends LightningElement {
    @api label = 'Ouvrir catalogue';

    handleClick() {
        // Dispatch a global event to trigger the catalog modal
        window.dispatchEvent(new CustomEvent('openCatalog'));
    }
}