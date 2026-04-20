import { LightningElement, api, track, wire } from 'lwc';
import getMembersModalData from '@salesforce/apex/MembreCommissionController.getMembersModalData';

export default class CommitteeMembersList extends LightningElement {
    @api recordId; // Commission ID
    @track members = [];
    @track memberCount = 0;

    connectedCallback() {
        this.loadMembers();
    }

    async loadMembers() {
        try {
            // Reusing your existing controller!
            const data = await getMembersModalData({ comiteId: this.recordId });
            
            this.members = data.existingMembers.map(m => {
                let name = '';
                let typeLabel = 'Contact';
                let initials = '';

                if (m.Contact_Externe__c) {
                    name = `${m.Contact_Externe__r.FirstName || ''} ${m.Contact_Externe__r.Name || ''}`.trim();
                }

                // Calculate Initials
                const parts = name.trim().split(' ');
                if (parts.length >= 2) initials = (parts[0][0] + parts[1][0]).toUpperCase();
                else if (parts.length === 1) initials = parts[0].substring(0, 2).toUpperCase();

                return {
                    Id: m.Id,
                    name: name,
                    role: m.Role__c,
                    typeLabel: typeLabel,
                    hasKeys: m.hasKeys__c,
                    // Assuming you have a field for "Unlocked", if not, remove this logic
                    hasUnlocked: m.A_Deverrouille_Coffre__c, 
                    initials: initials,
                    avatarClass: 'avatar avatar-purple'
                };
            });
            this.memberCount = this.members.length;

        } catch (error) {
            console.error('Error loading members', error);
        }
    }

    get hasMembers() {
        return this.memberCount > 0;
    }
}