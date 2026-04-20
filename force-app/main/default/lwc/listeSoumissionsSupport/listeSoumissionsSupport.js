import { LightningElement, wire, track } from 'lwc';
import getMySoumissions from '@salesforce/apex/SoumissionAO_Controller.getMySoumissions';
import getConversationId from '@salesforce/apex/SoumissionAO_Controller.getConversationId';
import getMessages from '@salesforce/apex/SoumissionAO_Controller.getMessages';
import sendMessage from '@salesforce/apex/SoumissionAO_Controller.sendMessage';
import attachFileToMessage from '@salesforce/apex/SoumissionAO_Controller.attachFileToMessage';
import uploadContentVersion from '@salesforce/apex/SoumissionAO_Controller.uploadContentVersion';
import { refreshApex } from '@salesforce/apex';
import Id from '@salesforce/user/Id';

export default class ListeSoumissionsSupport extends LightningElement {
    @track soumissions = [];
    @track messages = [];
    @track uploadedFiles = []; // The queue for files before sending
    @track selectedSoumissionId;
    @track newMessageText = '';
    
    conversationId;
    isSending = false;
    currentUserId = Id;
    wiredSoumissionsResult;

    // Computed property for the Send button state
    get isSendDisabled() {
        return this.isSending || (!this.newMessageText.trim() && this.uploadedFiles.length === 0);
    }

    extractFilenameFromUrl(url) {
        if (!url) return null;
        try {
            const parts = url.split('/');
            let last = parts.pop() || parts.pop(); // handle potential trailing slash
            // If query string exists, strip it
            last = last.split('?')[0].split('#')[0];
            return decodeURIComponent(last.replace(/\+/g, ' '));
        } catch (e) {
            return null;
        }
    }

    getIconNameForFilename(nameOrUrl) {
        const name = nameOrUrl || '';
        let filename = name;
        // If this looks like a URL, try to extract the filename
        if (filename.indexOf('/') !== -1) filename = this.extractFilenameFromUrl(filename) || filename;
        const parts = filename.split('.');
        const ext = parts.length > 1 ? parts.pop().toLowerCase() : '';

        switch (ext) {
            case 'pdf': return 'doctype:pdf';
            case 'txt': return 'doctype:txt';
            case 'png':
            case 'jpg':
            case 'jpeg':
            case 'gif': return 'doctype:image';
            case 'doc':
            case 'docx': return 'doctype:word';
            case 'xls':
            case 'xlsx':
            case 'csv': return 'doctype:excel';
            default: return 'doctype:attachment';
        }
    }

    @wire(getMySoumissions)
    wiredSoums(result) {
        this.wiredSoumissionsResult = result;
        if (result.data) {
            this.soumissions = result.data.map(s => ({
                ...s,
                computedClass: `soum-item ${this.selectedSoumissionId === s.Id ? 'active' : ''}`,
                unreadCount: Math.floor(Math.random() * 3) // Simulating unread count for demo
            }));
        }
    }

    get selectedSoumName() {
        const found = this.soumissions.find(s => s.Id === this.selectedSoumissionId);
        return found ? found.Appel_Offres__r.Name : '';
    }

    /**
     * Handle selecting a thread from the sidebar
     */
    async handleSelectSoumission(event) {
        const soumId = event.currentTarget.dataset.id;
        if (this.selectedSoumissionId === soumId) return;

        this.selectedSoumissionId = soumId;

        // Immediately clear visible messages and conversationId to avoid showing
        // the previously-selected thread while we fetch the new conversation.
        this.messages = [];
        this.conversationId = null;

        // Update UI selection classes
        this.soumissions = this.soumissions.map(s => ({
            ...s,
            computedClass: `soum-item ${this.selectedSoumissionId === s.Id ? 'active' : ''}`
        }));

        try {
            this.conversationId = await getConversationId({ recordId: this.selectedSoumissionId });
            if (this.conversationId) {
                await this.loadMessages();
            } else {
                // ensure UI shows empty state when no conversation exists
                this.messages = [];
            }
        } catch (error) {
            console.error('Error fetching conversation ID', error);
            // defensive: clear messages so stale content isn't shown on errors
            this.messages = [];
            this.conversationId = null;
        }
    }

    /**
     * Load message history and parse file links
     */
    async loadMessages() {
        try {
            const data = await getMessages({ conversationId: this.conversationId });
            
            this.messages = data.map(m => {
                // Start with any server-provided attachments (if the API returns them).
                // The Apex controller returns `files`, older versions or other endpoints may return `attachments`.
                const serverProvided = (m.attachments || m.files || m.Files) || [];
                const serverAtts = serverProvided.map(att => {
                    const downloadUrl = att.downloadUrl || `/sfc/servlet.shepherd/document/download/${att.documentId || att.ContentDocumentId || att.documentId}`;
                    const title = att.title || att.name || att.fileName || att.Title || this.extractFilenameFromUrl(downloadUrl) || 'Document';
                    return {
                        title: title,
                        downloadUrl: downloadUrl,
                        iconName: this.getIconNameForFilename(title || downloadUrl),
                        iconClass: (m.senderId === this.currentUserId) ? 'white-icon' : 'default-icon'
                    };
                });

                // Parse file links embedded in the text (pattern: 📎 Name: URL)
                const parsed = this.parseFileLinks(m.text).map(p => ({
                    ...p,
                    iconName: this.getIconNameForFilename(p.title || p.downloadUrl),
                    iconClass: (m.senderId === this.currentUserId) ? 'white-icon' : 'default-icon'
                }));

                // Merge both sources of attachments
                const attachments = [...serverAtts, ...parsed];

                // Clean text: remove embedded file link anchors and common placeholders
                let cleanText = m.text || '';
                cleanText = cleanText.replace(/📎\s+[^:]+:\s+https?:\/\/[^\n\s]+/g, '');
                // Remove generic placeholder text often used when only files are sent
                cleanText = cleanText.replace(/Document\(s\) joint\(s\)/gi, '');
                cleanText = cleanText.replace(/Fichier joint\s*:\s*.+/gi, '');
                cleanText = cleanText.replace(/https?:\/\/[^\s]+/g, '');
                cleanText = cleanText.replace(/\n{2,}/g, '\n').trim();

                return {
                    ...m,
                    cleanMessage: cleanText,
                    hasFiles: attachments.length > 0,
                    files: attachments,
                    className: m.senderId === this.currentUserId ? 'msg-row mine' : 'msg-row theirs',
                    formattedDate: new Date(m.createdDate).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
                };
            });

            this.scrollToBottom();
        } catch (error) {
            console.error('Error loading messages', error);
        }
    }

    /**
     * Helper to extract file info from text links
     */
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

    /**
     * File Queuing Logic
     */
    handleAttachClick() {
        this.template.querySelector('.file-input-hidden').click();
    }

    async handleFilesSelected(event) {
        const files = Array.from(event.target.files);
        if (files.length === 0) return;

        for (const file of files) {
            try {
                const base64Content = await this.readFileAsBase64(file);
                // Extract just the base64 string, removing the data type prefix
                const base64Data = base64Content.split(',')[1];

                this.uploadedFiles = [...this.uploadedFiles, {
                    tempId: Date.now() + Math.random(),
                    name: file.name,
                    base64Data: base64Data
                }];
            } catch (err) {
                console.error('File reading failed', err);
            }
        }
        event.target.value = null; // Reset input so same file can be picked again
    }

    readFileAsBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result);
            reader.onerror = (e) => reject(e);
            reader.readAsDataURL(file);
        });
    }

    handleRemoveUploadedFile(event) {
        const id = event.currentTarget.dataset.id;
        this.uploadedFiles = this.uploadedFiles.filter(f => f.tempId != id);
    }

    /**
     * Main Sending Logic (Text + All Queued Files)
     */
    async handleSendMessage() {
        if (this.isSendDisabled) return;

        this.isSending = true;
        try {
            // 1. Create the Message record first
            // If user only attached files and no text, send empty text so we don't display a placeholder
            const outgoingText = this.newMessageText.trim() || '';
            const messageId = await sendMessage({ conversationId: this.conversationId, text: outgoingText });

            // 2. Upload and Link all queued files
            if (this.uploadedFiles.length > 0) {
                for (const file of this.uploadedFiles) {
                    const contentDocId = await uploadContentVersion({ 
                        fileName: file.name, 
                        base64Data: file.base64Data 
                    });
                    await attachFileToMessage({ 
                        messageId: messageId, 
                        contentDocumentId: contentDocId 
                    });
                }
            }

            // 3. Reset Composer
            this.newMessageText = '';
            this.uploadedFiles = [];

            // Ensure the visible textarea is cleared immediately (defensive: DOM value sometimes lags)
            const ta = this.template.querySelector('.chat-textarea');
            if (ta) {
                ta.value = '';
                ta.focus();
            }
            
            // 4. Reload History
            await this.loadMessages();
        } catch (error) {
        } finally {
            this.isSending = false;
        }
    }

    handleInputChange(e) {
        this.newMessageText = e.target.value;
    }

    handleKeyPress(e) {
        if (e.key === 'Enter' && !e.shiftKey) {
            e.preventDefault();
            this.handleSendMessage();
        }
    }

    handlePreviewFile(event) {
        const url = event.currentTarget.dataset.url;
        if (url) window.open(url, '_blank');
    }

    scrollToBottom() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const el = this.template.querySelector('.message-viewport');
            if (el) el.scrollTop = el.scrollHeight;
        }, 100);
    }
}