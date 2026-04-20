import { LightningElement, api } from 'lwc';

export default class AtlantaDateDisplay extends LightningElement {
    @api value;
    @api showTime = false;

    get formattedValue() {
        if (!this.value) {
            return '-';
        }

        const options = {
            day: 'numeric',
            month: 'long',
            year: 'numeric',
        };

        if (this.showTime) {
            options.hour = '2-digit';
            options.minute = '2-digit';
            options.hour12 = false;
        }

        return new Intl.DateTimeFormat('fr-FR', options).format(new Date(this.value));
    }
}