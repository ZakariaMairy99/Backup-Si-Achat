import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Apex Integrations
import getApprovalStepsJson from '@salesforce/apex/ApprovalProcessActionsControllerV2.getApprovalStepsJson';
import approvProcessAction from '@salesforce/apex/ApprovalProcessActionsControllerV2.approvProcessAction';
import submitProcessAction from '@salesforce/apex/ApprovalProcessActionsControllerV2.submitProcessAction';
import validateApprovalAction from '@salesforce/apex/ApprovalProcessActionsControllerV2.validateApprovalAction';
import getUsersbyIds from '@salesforce/apex/ApprovalsFlowController.getUsersbyIds';

export default class ApprovalPathVisualizerV2 extends LightningElement {
    @api recordId;
    @api objectApiName;

    @track steps = [];
    @track processStatus = 'Initiale';
    @track isLoading = true;
    @track isActionable = false;
    @track showCommentModal = false;
    @track actionType = ''; // 'Approve' or 'Reject'
    @track comment = '';
    _wireInitialized = false;

    // Trigger refresh when record data changes externally.
    @wire(getRecord, { recordId: '$recordId', layoutTypes: ['Compact'] })
    wiredRecord({ data, error }) {
        if (data) {
            if (!this._wireInitialized) {
                this._wireInitialized = true;
            }
            this.fetchApprovalData();
        } else if (error) {
            this.showToast('Erreur', this.parseError(error, 'Échec du chargement de la fiche.'), 'error');
            this.isLoading = false;
        }
    }

    // --- CORE DATA FETCHING ---
    fetchApprovalData() {
        if (!this.recordId) {
            this.steps = [];
            this.isActionable = false;
            this.isLoading = false;
            return;
        }

        this.isLoading = true;
        getApprovalStepsJson({ recordId: this.recordId })
            .then(result => {
                if (result && result.steps) {
                    this.processStatus = result.processStatus;
                    this.processSteps(result.steps);
                    this.checkUserActionability();
                } else {
                    this.steps = [];
                    this.processStatus = 'Initiale';
                    this.isActionable = false;
                    this.isLoading = false;
                }
            })
            .catch(error => {
                this.showToast('Erreur', this.parseError(error, 'Échec du chargement du parcours.'), 'error');
                this.isLoading = false;
            });
    }

    processSteps(rawSteps) {
        let userIds = new Set();
        
        // 1. Identify users to fetch photos
        rawSteps.forEach(step => {
            if (step.isUser && step.ApprovalID) userIds.add(step.ApprovalID);
            if (step.delegatedIsUser && step.delegatedApprovalId) userIds.add(step.delegatedApprovalId);
        });

        // 2. Fetch User Photos & Map the UI
        if (userIds.size > 0) {
            getUsersbyIds({ usersId: Array.from(userIds) })
                .then(userMap => {
                    this.buildUIArray(rawSteps, userMap);
                })
                .catch(err => {
                    console.error('Error fetching users', err);
                    this.buildUIArray(rawSteps, {}); // fallback without photos
                });
        } else {
            this.buildUIArray(rawSteps, {});
        }
    }

    buildUIArray(rawSteps, userMap) {
        this.steps = rawSteps.map((step, index) => {
            // Determine Identity Type
            const isExternalEmail = step.isUser && !step.ApprovalID;
            const isGroup = !step.isUser;
            const isDelegated = step.delegatedApprovalId != null;

            // Resolve ID & Name to display
            let displayId = isDelegated ? step.delegatedApprovalId : step.ApprovalID;
            let displayName = isDelegated ? `Délégué(e): ${step.delegatedApprovalName}` : step.ApprovalName;
            displayName = displayName || 'Approbateur non défini';
            let avatarUrl = (displayId && userMap[displayId]) ? userMap[displayId].SmallPhotoUrl : null;
            let initials = this.getInitials(displayName);

            // Resolve Status CSS Class
            let badgeClass = 'slds-badge ';
            let rowClass = 'step-row ';
            if (step.stepStatus === 'Approuvé(e)') badgeClass += 'badge-approved';
            else if (step.stepStatus === 'Rejeté(e)') badgeClass += 'badge-rejected';
            else if (step.stepStatus === 'En cours') badgeClass += 'badge-inprogress';
            else badgeClass += 'badge-initial';
            if (step.stepStatus === 'Approuvé(e)') rowClass += 'step-row--approved';
            else if (step.stepStatus === 'Rejeté(e)') rowClass += 'step-row--rejected';
            else if (step.stepStatus === 'En cours') rowClass += 'step-row--inprogress';
            else rowClass += 'step-row--initial';

            return {
                id: `${step.orderStep}-${index}-${displayId || displayName || 'unknown'}`,
                name: displayName,
                originalName: isDelegated ? `de: ${step.ApprovalName}` : '',
                role: step.role || 'Approbateur',
                roleLine: `Rôle : ${step.role || 'Approbateur'}`,
                status: step.stepStatus,
                statusLine: `Status : ${step.stepStatus || 'Initiale'}`,
                isExternal: isExternalEmail,
                isGroup: isGroup,
                isUser: (!isExternalEmail && !isGroup),
                avatarUrl: avatarUrl,
                initials: initials,
                badgeClass: badgeClass,
                rowClass: rowClass,
                isObservator: step.IsObservator,
                isLast: index === rawSteps.length - 1
            };
        });
        this.isLoading = false;
    }

    checkUserActionability() {
        validateApprovalAction({ recordId: this.recordId })
            .then(errorMsg => {
                // If errorMsg is null, the current user can act.
                this.isActionable = (errorMsg == null);
            })
            .catch(() => {
                this.isActionable = false;
            });
    }

    // --- ACTIONS ---
    handleSubmit() {
        if (this.isLoading || !this.hasSteps) return;
        this.isLoading = true;
        submitProcessAction({ recordId: this.recordId, comment: 'Soumis pour approbation via Système V2' })
            .then(() => {
                this.showToast('Succès', 'Le processus d\'approbation a été lancé.', 'success');
                this.fetchApprovalData();
            })
            .catch(error => {
                this.showToast('Erreur', this.parseError(error, 'La soumission a échoué.'), 'error');
                this.isLoading = false;
            });
    }

    openApproveModal() {
        if (!this.isActionable || this.isLoading) return;
        this.actionType = 'Approve';
        this.comment = '';
        this.showCommentModal = true;
    }

    openRejectModal() {
        if (!this.isActionable || this.isLoading) return;
        this.actionType = 'Reject';
        this.comment = '';
        this.showCommentModal = true;
    }

    closeModal() {
        this.showCommentModal = false;
    }

    handleCommentChange(event) {
        this.comment = event.target.value;
    }

    confirmAction() {
        if (this.isLoading || !this.isActionable) return;
        this.isLoading = true;
        this.showCommentModal = false;
        let isApprove = (this.actionType === 'Approve');

        approvProcessAction({ recordId: this.recordId, comment: this.comment, isApprove: isApprove })
            .then(() => {
                this.showToast('Succès', `L'enregistrement a été ${isApprove ? 'approuvé' : 'rejeté'}.`, 'success');
                this.fetchApprovalData();
            })
            .catch(error => {
                this.showToast('Erreur', this.parseError(error, 'Action refusée par le serveur.'), 'error');
                this.isLoading = false;
            });
    }

    // --- UTILS ---
    getInitials(name) {
        if (!name) return '??';
        let parts = name.split(' ');
        if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase();
        return name.substring(0, 2).toUpperCase();
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    parseError(error, fallbackMessage) {
        if (!error) return fallbackMessage;
        if (Array.isArray(error.body)) {
            return error.body.map(entry => entry.message).join(', ');
        }
        if (error.body && error.body.message) {
            return error.body.message;
        }
        if (error.message) {
            return error.message;
        }
        return fallbackMessage;
    }

    get isStatusInitial() {
        return this.processStatus === 'Initiale';
    }

    get hasSteps() {
        return this.steps.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasSteps;
    }

    get processStatusClass() {
        const status = this.processStatus || 'Initiale';
        if (status === 'Approuvé(e)' || status === 'Validé(e)') {
            return 'workflow-summary status-summary-approved';
        }
        if (status === 'Rejeté(e)') {
            return 'workflow-summary status-summary-rejected';
        }
        if (status === 'En cours') {
            return 'workflow-summary status-summary-inprogress';
        }
        return 'workflow-summary status-summary-initial';
    }
}