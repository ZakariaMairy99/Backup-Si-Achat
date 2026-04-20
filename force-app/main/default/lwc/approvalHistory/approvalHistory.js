import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import LightningConfirm from 'lightning/confirm';

/**
 * approvalHistory
 * - Generic, service-driven approval/history table
 * - Expects `serviceInstance` implementing:
 *    - async getHistory(recordId)
 *    - async deleteVersion(recordId)
 */
export default class ApprovalHistory extends NavigationMixin(LightningElement) {
    @api recordId;
    @api serviceInstance;

    // Presentation / behavior
    @api title = 'Historique des Modifications';
    @api iconName = 'custom:custom18';
    @api emptyMessage = 'Aucun historique de modification disponible.';
    @api deleteConfirmMessage = 'Êtes-vous sûr de vouloir supprimer cette révision ? Cette action est irréversible.';
    @api deleteSuccessMessage = 'La révision a été supprimée.';
    @api nonDeletableStatuses = ['Validé(e)', 'Archivé'];
    @api showDeleteAction = false;
    @api showRefreshButton = false;

    @track history = [];
    isLoading = false;

    connectedCallback() {
        this.fetchHistory();
    }

    async fetchHistory() {
        if (!this.serviceInstance || typeof this.serviceInstance.getHistory !== 'function') {
            this.history = [];
            return;
        }

        try {
            this.isLoading = true;
            const data = await this.serviceInstance.getHistory(this.recordId);
            this.history = (data || []).map(item => ({
                ...item,
                canDelete: this.showDeleteAction && !this.nonDeletableStatuses.includes(item.status)
            }));
        } catch (error) {
            const msg = error?.body?.message || error?.message || 'Erreur lors du chargement de l\'historique.';
            this.showToast('Erreur', msg, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleTableRefresh() {
        return this.fetchHistory();
    }

    handleNavigate(event) {
        event.preventDefault();
        const targetId = event.currentTarget.dataset.id;
        this.navigateToRecord(targetId);
    }

    async handleDelete(event) {
        const targetId = event.currentTarget.dataset.id;
        const recordInList = this.history.find(item => item.id === targetId);
        const parentId = recordInList ? recordInList.parentId : null;

        const result = await LightningConfirm.open({
            message: this.deleteConfirmMessage,
            variant: 'headerless',
            label: 'Confirmation de suppression',
        });

        if (!result) return;

        if (!this.serviceInstance || typeof this.serviceInstance.deleteVersion !== 'function') {
            this.showToast('Erreur', 'Service non disponible pour la suppression.', 'error');
            return;
        }

        try {
            await this.serviceInstance.deleteVersion(targetId);
            this.showToast('Succès', this.deleteSuccessMessage, 'success');

            if (targetId === this.recordId) {
                if (parentId) {
                    this.navigateToRecord(parentId);
                } else {
                    await this.fetchHistory();
                }
            } else {
                await this.fetchHistory();
            }
        } catch (error) {
            const msg = error?.body?.message || error?.message || 'Erreur lors de la suppression.';
            this.showToast('Erreur', msg, 'error');
        }
    }

    navigateToRecord(targetId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: targetId,
                actionName: 'view'
            }
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}