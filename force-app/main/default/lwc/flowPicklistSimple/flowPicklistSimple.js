import { LightningElement, api } from 'lwc';

export default class FlowPicklistSimple extends LightningElement {
    @api name = 'flowPicklistSimple';
    @api label = '';
    @api placeholder = '';
    @api isRequired = false;
    @api noneLabel = '--Aucune--';
    @api allowNone;
    // Accept a simple comma-separated choices string. Example:
    // "Label1:Value1,Label2:Value2,Label3" (if no value provided, label used as value)
    @api choices = '';
    // Flow can also pass a Choice[] (Record Choice Set / Collection Choice Set / Picklist Choice Set)
    @api choicesCollection;
    // value is exposed to Flow (output)
    @api value = '';

    get optionsComputed() {
        const out = [];
        const includeNone = (this.allowNone === false) ? false : true;
        if (includeNone) {
            out.push({ label: this.noneLabel, value: '' });
        }

        // If Flow passed a Choice[] (Record/Collection/Picklist Choice Set), use it
        if (this.choicesCollection && Array.isArray(this.choicesCollection) && this.choicesCollection.length) {
            for (const c of this.choicesCollection) {
                // Choice objects from Flow expose label and value
                out.push({ label: c.label, value: c.value });
            }
            return out;
        }

        if (!this.choices) return out;

        const items = this.choices.split(',');
        for (let raw of items) {
            raw = raw && raw.trim();
            if (!raw) continue;
            let label = raw;
            let value = raw;
            const sepIndex = raw.indexOf(':') !== -1 ? raw.indexOf(':') : raw.indexOf('|');
            if (sepIndex > 0) {
                label = raw.substring(0, sepIndex).trim();
                value = raw.substring(sepIndex + 1).trim();
            }
            out.push({ label, value });
        }

        return out;
    }

    handleChange(event) {
        this.value = event.detail.value;
        this.dispatchEvent(new CustomEvent('change', { detail: { value: this.value } }));
    }
}