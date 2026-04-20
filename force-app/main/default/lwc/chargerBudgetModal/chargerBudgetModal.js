import { LightningElement } from 'lwc';
import { FlowNavigationFinishEvent } from 'lightning/flowSupport';

export default class ChargerBudgetModal extends LightningElement {
    handleFinish() {
        this.dispatchEvent(new FlowNavigationFinishEvent());
    }
}