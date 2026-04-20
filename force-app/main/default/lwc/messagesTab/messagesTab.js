import { LightningElement, api, track } from 'lwc';
import getConversationId from '@salesforce/apex/SoumissionAO_Controller.getConversationId';
import getMessages from '@salesforce/apex/SoumissionAO_Controller.getMessages';
import Id from '@salesforce/user/Id';

export default class MessagesTab extends LightningElement {
    @api recordId; // allow usage directly on Soumission__c record page
    @api soumissionId; // backwards compatibility
    @track messages = [];
    @track loading = false;
    currentUserId = Id;

    get effectiveSoumissionId() {
        return this.recordId || this.soumissionId;
    }

    get hasMessages() {
        return Array.isArray(this.messages) && this.messages.length > 0;
    }

    connectedCallback() {
        this.load();
    }

    renderedCallback() {
        // if recordId/soumissionId changes after render, load
        if (this._lastLoadedId !== this.effectiveSoumissionId) {
            this.load();
        }
    }

    async load() {
        if (!this.effectiveSoumissionId) {
            this.messages = [];
            return;
        }
        this.loading = true;
        try {
            this._lastLoadedId = this.effectiveSoumissionId;
            const convId = await getConversationId({ recordId: this.effectiveSoumissionId });
            if (!convId) {
                this.messages = [];
                return;
            }
            const data = await getMessages({ conversationId: convId });
            this.messages = data.map(m => {
                const files = this.normalizeAttachments(m);
                return {
                Id: m.Id,
                senderName: m.senderName || m.from || 'Utilisateur',
                formattedDate: new Date(m.createdDate).toLocaleTimeString([], {hour:'2-digit', minute:'2-digit'}),
                cleanMessage: (m.text || '').replace(/https?:\/\/[\S]+/g, '').trim(),
                isMine: m.senderId === this.currentUserId,
                className: m.senderId === this.currentUserId ? 'msg-row mine' : 'msg-row theirs',
                hasFiles: files.length > 0,
                files: files
                };
            });
        } catch (e) {
            this.messages = [];
            // swallow errors for now
            console.error(e);
        } finally {
            this.loading = false;
        }
    }

    normalizeAttachments(m) {
        const result = [];
        const serverProvided = (m.attachments || m.files || m.Files) || [];
        for (const att of serverProvided) {
            const downloadUrl = att.downloadUrl || `/sfc/servlet.shepherd/document/download/${att.documentId || att.ContentDocumentId || att.documentId}`;
            const title = att.title || att.name || att.fileName || att.Title || this.extractFilenameFromUrl(downloadUrl) || 'Document';
            result.push({
                title: title,
                downloadUrl: downloadUrl
            });
        }
        // Parse file links embedded in the text (pattern: 📎 Name: URL)
        const parsed = this.parseFileLinks(m.text);
        return [...result, ...parsed];
    }

    parseFileLinks(text) {
        if (!text) return [];
        const attachments = [];
        const pattern = /📎\s+([^:]+):\s+(https?:\/\/[^\n\s]+)/g;
        let match;

        while ((match = pattern.exec(text)) !== null) {
            attachments.push({
                title: match[1].trim(),
                downloadUrl: match[2].trim()
            });
        }
        return attachments;
    }

    extractFilenameFromUrl(url) {
        if (!url) return null;
        try {
            const parts = url.split('/');
            let last = parts.pop() || parts.pop();
            last = last.split('?')[0].split('#')[0];
            return decodeURIComponent(last.replace(/\+/g, ' '));
        } catch (e) {
            return null;
        }
    }
}