import { api, LightningElement } from 'lwc';

export default class LwcSteps extends LightningElement {
    _steps = ["Home", "Gallery"];

    @api 
    set steps(value) {
        this._steps = value;
        // this.selectedSteps = this._steps.filter(step => step.selected);
    }

    get steps() {
        return this._steps;
    }

}