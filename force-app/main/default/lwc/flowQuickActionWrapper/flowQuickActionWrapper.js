import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class FlowQuickActionWrapper extends LightningElement {
  // Public properties you can configure (no hardcoding required)
  @api flowApiName;          // required: set this when adding the component as an action
  @api toastTitle = 'Success';
  @api toastMessage = 'Operation completed successfully';
  @api toastVariant = 'success'; // 'info' | 'success' | 'warning' | 'error'
  @api autoCloseDelay = 0;   // optional delay (ms) before closing the quick action/modal

  // fallback if someone forgets to set flowApiName
  get effectiveFlowApiName() {
    return this.flowApiName || ''; // empty string prevents the flow from starting if not provided
  }

  handleStatusChange(event) {
    const status = event.detail && event.detail.status;
    if (status === 'FINISHED') {
      this.dispatchEvent(new ShowToastEvent({
        title: this.toastTitle,
        message: this.toastMessage,
        variant: this.toastVariant
      }));

      // close modal / quick action after optional delay
      const delay = Number(this.autoCloseDelay) || 0;
      if (delay > 0) {
        window.setTimeout(() => {
          this.dispatchEvent(new CloseActionScreenEvent());
        }, delay);
      } else {
        this.dispatchEvent(new CloseActionScreenEvent());
      }
    }
  }
}