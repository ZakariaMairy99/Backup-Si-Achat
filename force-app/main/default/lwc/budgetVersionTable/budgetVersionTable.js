import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getBudgetHistory from '@salesforce/apex/ApprovalProcessActionsController.getBudgetHistory';
import deleteBudgetVersion from '@salesforce/apex/ApprovalProcessActionsController.deleteBudgetVersion';

/**
 * Delegate to `c-approval-history` by providing a serviceInstance
 * that wraps existing Apex methods used by the previous implementation.
 */
export default class BudgetVersionTable extends NavigationMixin(LightningElement) {
    @api recordId;

    // The object passed to <c-approval-history service-instance={serviceInstance}>
    serviceInstance = {
        getHistory: async (recordId) => {
            const resp = await getBudgetHistory({ recordId }) || [];

            // Improved UX color mapping:
            // - Green for validated/approved
            // - Red for rejected
            // - Yellow for in-progress
            // - Gray or light for archived/drafts
            const statusClassMap = {
                'Validé(e)': 'slds-badge status-green',
                'Approuvé(e)': 'slds-badge status-green',
                'Rejeté(e)': 'slds-badge status-red',
                'Archivé': 'slds-badge status-gray',
                'En cours de création': 'slds-badge status-yellow',
                'En cours de validation': 'slds-badge status-yellow',
                'Brouillon': 'slds-badge status-light'
            };

            return resp.map(item => {
                const badgeClass = statusClassMap[item.status] || 'slds-badge status-light';
                const rowClass = (item.id === recordId) ? 'current-row' : '';

                return {
                    ...item,
                    badgeClass,
                    rowClass
                };
            });
        },
        deleteVersion: async (id) => {
            return deleteBudgetVersion({ recordId: id });
        }
    };

    // Options forwarded to the child component via markup
    showDeleteAction = true;
    showRefreshButton = true;
}