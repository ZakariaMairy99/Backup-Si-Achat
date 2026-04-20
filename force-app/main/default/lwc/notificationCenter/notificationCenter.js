import { LightningElement, track, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';
import getSupplierNotifications from '@salesforce/apex/SupplierPortalController.getSupplierNotifications';
import markNotificationAsRead from '@salesforce/apex/SupplierPortalController.markNotificationAsRead';
import markAllNotificationsAsRead from '@salesforce/apex/SupplierPortalController.markAllNotificationsAsRead';
import updateInvitationStatus from '@salesforce/apex/SupplierPortalController.updateInvitationStatus';
import updateRestrictedRfqInvitationStatus from '@salesforce/apex/SupplierPortalController.updateRestrictedRfqInvitationStatus';

export default class NotificationCenter extends NavigationMixin(LightningElement) {
    @track isOpen = false;
    @track activeTab = 'all';
    @track notifications = [];
    wiredNotificationsResult;

    @wire(getSupplierNotifications)
    wiredNotifications(result) {
        this.wiredNotificationsResult = result;
        const { data, error } = result;

        if (data) {
            this.notifications = data.map((row) => this.toUiNotification(row));
        } else if (error) {
            this.notifications = [];
            // eslint-disable-next-line no-console
            console.error('Erreur chargement notifications:', error);
        }
    }

    connectedCallback() {
        this._outsideClickHandler = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this._outsideClickHandler);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this._outsideClickHandler);
    }

    handleOutsideClick() {
        if (this.isOpen) {
            this.isOpen = false;
        }
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    togglePanel(event) {
        event.stopPropagation();
        this.isOpen = !this.isOpen;
    }

    closePanel(event) {
        event.stopPropagation();
        this.isOpen = false;
    }

    handleTabChange(event) {
        event.stopPropagation();
        this.activeTab = event.currentTarget.dataset.tab;
    }

    async handleMarkAllRead(event) {
        event.stopPropagation();
        await markAllNotificationsAsRead();
        this.notifications = this.notifications.map((item) => ({ ...item, unread: false }));
        await this.refreshNotifications();
    }

    async handleNotificationClick(event) {
        event.stopPropagation();
        const id = event.currentTarget.dataset.id;
        const target = this.notifications.find((item) => item.id === id);
        if (!target) {
            return;
        }

        if (target?.unread) {
            await markNotificationAsRead({ invitationId: id });
        }

        this.notifications = this.notifications.map((item) => {
            if (item.id !== id) {
                return item;
            }
            return { ...item, unread: false };
        });

        this.isOpen = false;
        this.navigateToNotificationTarget(target);
        await this.refreshNotifications();
    }

    async handleAcceptInvite(event) {
        event.stopPropagation();
        const id = event.currentTarget.dataset.id;
        const target = this.notifications.find((item) => item.id === id);
        if (!target) {
            return;
        }

        if (target.aoId) {
            await updateInvitationStatus({ aoId: target.aoId, newStatus: 'Accepté' });
        } else if (target.rfqId) {
            await updateRestrictedRfqInvitationStatus({ rfqId: target.rfqId, newStatus: 'Accepté' });
        }

        await markNotificationAsRead({ invitationId: id });

        this.notifications = this.notifications.map((item) => {
            if (item.id !== id) {
                return item;
            }
            return { ...item, invitationStatus: 'accepted', unread: false };
        });
        await this.refreshNotifications();
    }

    async handleDeclineInvite(event) {
        event.stopPropagation();
        const id = event.currentTarget.dataset.id;
        const target = this.notifications.find((item) => item.id === id);
        if (!target) {
            return;
        }

        if (target.aoId) {
            await updateInvitationStatus({ aoId: target.aoId, newStatus: 'Décliné' });
        } else if (target.rfqId) {
            await updateRestrictedRfqInvitationStatus({ rfqId: target.rfqId, newStatus: 'Décliné' });
        }

        await markNotificationAsRead({ invitationId: id });

        this.notifications = this.notifications.map((item) => {
            if (item.id !== id) {
                return item;
            }
            return { ...item, invitationStatus: 'declined', unread: false };
        });
        await this.refreshNotifications();
    }

    get unreadCount() {
        return this.notifications.filter((item) => item.unread).length;
    }

    get hasUnread() {
        return this.unreadCount > 0;
    }

    get filteredNotifications() {
        if (this.activeTab === 'unread') {
            return this.notifications.filter((item) => item.unread);
        }
        return this.notifications;
    }

    /*get renderedNotifications() {
        return this.filteredNotifications.map((item) => ({
            ...item,
            rowClass: `notification-row${item.unread ? ' unread' : ''}`,
            initials: item.avatarLabel,
            showInviteActions: item.kind === 'invite' && item.invitationStatus === 'pending',
            inviteAccepted: item.invitationStatus === 'accepted',
            inviteDeclined: item.invitationStatus === 'declined'
        }));
    }*/
   get renderedNotifications() {
    return this.filteredNotifications.map((item) => ({
        ...item,
        rowClass: `notification-row${item.unread ? ' unread' : ''}`,
        initials: item.avatarLabel,
        avatarClass: item.avatarLabel === 'DA' ? 'avatar-da' : 'avatar-ao',
        showInviteActions: item.kind === 'invite' && item.invitationStatus === 'pending',
        inviteAccepted: item.invitationStatus === 'accepted',
        inviteDeclined: item.invitationStatus === 'declined'
    }));
}

    get allTabClass() {
        return this.activeTab === 'all' ? 'tab-btn active' : 'tab-btn';
    }

    get unreadTabClass() {
        return this.activeTab === 'unread' ? 'tab-btn active' : 'tab-btn';
    }

    get unreadTabLabel() {
        return `Non lus (${this.unreadCount})`;
    }

    toUiNotification(row) {
        const normalizedStatus = this.normalizeStatus(row.invitationStatus);
        const typeLabel = row.type === 'RFQ' ? 'la consultation restreinte' : 'l\'appel d\'offres';

        return {
            id: row.invitationId,
            aoId: row.aoId,
            rfqId: row.rfqId,
            avatarLabel: row.type === 'RFQ' ? 'DA' : 'AO',
            message: `Vous etes invite a ${typeLabel}`,
            target: row.title,
            dateLabel: this.formatDate(row.invitationDate),
            meta: this.getStatusMetaLabel(row.invitationStatus),
            unread: row.unread === true,
            kind: 'invite',
            invitationStatus: normalizedStatus
        };
    }

    normalizeStatus(status) {
        const value = (status || '').toLowerCase();
        if (value.includes('accept')) {
            return 'accepted';
        }
        if (value.includes('decl') || value.includes('décl')) {
            return 'declined';
        }
        return 'pending';
    }

    getStatusMetaLabel(status) {
        const value = (status || '').toLowerCase();
        if (value.includes('accept')) {
            return 'Invitation acceptee';
        }
        if (value.includes('decl') || value.includes('décl')) {
            return 'Invitation refusee';
        }
        if (value.includes('cours')) {
            return 'En cours de creation';
        }
        return 'Invitation envoyee';
    }

    formatDate(value) {
        if (!value) {
            return '';
        }

        const date = new Date(value);
        if (Number.isNaN(date.getTime())) {
            return '';
        }

        return new Intl.DateTimeFormat('fr-FR', {
            day: '2-digit',
            month: 'short'
        }).format(date);
    }

    async refreshNotifications() {
        if (this.wiredNotificationsResult) {
            await refreshApex(this.wiredNotificationsResult);
        }
    }

    navigateToNotificationTarget(notification) {
        if (notification.aoId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: notification.aoId,
                    objectApiName: 'Appel_Offres__c',
                    actionName: 'view'
                }
            });
            return;
        }

        if (notification.rfqId) {
            this[NavigationMixin.Navigate]({
                type: 'comm__namedPage',
                attributes: { name: 'RFQ_Consultation_Detail__c' },
                state: { c__recordId: notification.rfqId }
            });
        }
    }

}