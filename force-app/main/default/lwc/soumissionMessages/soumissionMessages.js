import { LightningElement, api, track } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getMessages from '@salesforce/apex/MessageController.getMessages';
import sendMessage from '@salesforce/apex/MessageController.sendMessage';
import uploadFileContent from '@salesforce/apex/MessageController.uploadFileContent';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class SoumissionMessages extends LightningElement {
    // -------------------------------
    // API / Properties
    // -------------------------------
    @api
    set conversationId(val) {
        this._conversationId = val;
        if (val) this.initializeForConversation();
    }
    get conversationId() {
        return this._conversationId;
    }

    _conversationId = null;

    @track messages = [];
    @track isLoading = false;
    @track isSending = false;
    @track lastError = null;
    @track hasText = false;
    @track uploadedFiles = [];
    @track unread = false;

    // -------------------------------
    // Lifecycle
    // -------------------------------
    renderedCallback() {
        this.scrollToBottom();
    }

    // -------------------------------
    // Initialization
    // -------------------------------
    async initializeForConversation() {
        if (!this._conversationId) return;

        this.isLoading = true;
        this.lastError = null;

        try {
            const list = await getMessages({ conversationId: this._conversationId });
            this.messages = list.map(m => this.mapMessage(m));

            // Compute unread state: last message from other user => unread
            try {
                const lastMsg = list && list.length ? list[list.length - 1] : null;
                const lastFromOther = lastMsg && String(lastMsg.SenderId) !== String(USER_ID);
                this.unread = !!lastFromOther;
            } catch (e) {
                this.unread = false;
            }

            // Notify parent about unread state so it can show a badge elsewhere
            this.dispatchEvent(new CustomEvent('unreadchange', {
                detail: { conversationId: this._conversationId, unread: this.unread }
            }));

            // After updating messages, ensure the list scrolls to the bottom once DOM updates
            // Use a short timeout to allow the DOM to render the new items first.
            setTimeout(() => this.scrollToBottom(), 50);
        } catch (err) {
            this.lastError = 'Erreur de chargement';
            this.messages = [];
        } finally {
            this.isLoading = false;
        }
    }

    mapMessage(m) {
        const isMine = String(m.SenderId) === String(USER_ID);
        const raw = m.MessageText || '';
        let text = this.stripHtml(raw);

        // Map attachments with download URLs (from server-side attachments)
        let attachments = (m.attachments || []).map(att => ({
            ...att,
            title: att.title || att.name || att.fileName || '',
            documentId: att.documentId,
            downloadUrl: `/sfc/servlet.shepherd/document/download/${att.documentId}`
        }));

        // Parse embedded file-links inside the message text (pattern: 📎 FileName: https://...)
        const parsed = this.parseFileLinksFromText(text);
        if (parsed.length) {
            // add parsed attachments (with downloadUrl set to the parsed URL)
            attachments = [...attachments, ...parsed.map(p => ({
                title: p.title,
                documentId: p.title, // fallback key
                downloadUrl: p.downloadUrl
            }))];

            // remove the embedded anchors from the visible text
            text = text.replace(/📎\s+[^:]+:\s+https?:\/\/[^\n\s]+/g, '');
        }

        // Remove upload markers like "Fichier joint : filename" and any bare URLs
        text = text.replace(/^Fichier joint\s*:\s*.+$/gim, '');
        text = text.replace(/https?:\/\/[^\s]+/g, '');
        text = text.replace(/\n{2,}/g, '\n').trim();

        return {
            id: m.Id,
            displayAuthor: isMine ? 'Vous' : (m.SenderName || 'Utilisateur'),
            time: this.formatTime(m.CreatedDate),
            text: text,
            isMine: isMine,
            cssClass: isMine ? 'message-item mine' : 'message-item other',
            attachments: attachments,
            hasAttachments: attachments.length > 0
        };
    }

    parseFileLinksFromText(text) {
        if (!text) return [];
        const attachments = [];
        const pattern = /📎\s+([^:]+):\s+(https?:\/\/[^\n\s]+)/g;
        let match;
        while ((match = pattern.exec(text)) !== null) {
            attachments.push({ title: match[1].trim(), downloadUrl: match[2].trim() });
        }
        return attachments;
    }

    // Strip HTML tags/entities to produce safe plaintext for display
    stripHtml(html) {
        if (!html) return '';
        try {
            const tmp = document.createElement('div');
            tmp.innerHTML = html;
            const text = tmp.textContent || tmp.innerText || '';
            return text.trim();
        } catch (e) {
            return html;
        }
    }

    // -------------------------------
    // Input handling
    // -------------------------------
    handleKeyUp(e) {
        const val = e.target?.value?.trim() || '';
        this.hasText = val.length > 0;

        if (e.key === 'Enter' && !e.shiftKey) {
            e.preventDefault();
            this.handleSend();
        }
    }

    get sendDisabled() {
        return this.isSending || (!this.hasText && this.uploadedFiles.length === 0);
    }

    get hasUploadedFiles() {
        return this.uploadedFiles.length > 0;
    }

    formatFileSize(bytes) {
        if (!bytes) return '0 B';
        const k = 1024;
        const sizes = ['B', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return Math.round(bytes / Math.pow(k, i) * 100) / 100 + ' ' + sizes[i];
    }

    // -------------------------------
    // File Upload
    // -------------------------------
    handleAttachClick() {
        const fileInput = this.template.querySelector('input[type="file"]');
        if (fileInput) {
            fileInput.click();
        }
    }

    handleFileInputChange(event) {
        const files = Array.from(event.target.files || []);
        
        if (files.length === 0) return;

        // Upload each file to Salesforce
        this.uploadFilesToSalesforce(files);
        
        // Reset input
        event.target.value = '';
    }

    async uploadFilesToSalesforce(files) {
        const uploadPromises = files.map(file => this.uploadSingleFile(file));
        
        try {
            const results = await Promise.all(uploadPromises);
            const successCount = results.filter(r => r.success).length;
            
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Succès',
                    message: `${successCount} fichier(s) ajouté(s)`,
                    variant: 'success'
                })
            );
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({ title: 'Erreur', message: 'Erreur lors du téléchargement des fichiers', variant: 'error' }));
        }
    }

    async uploadSingleFile(file) {
        return new Promise((resolve) => {
            const reader = new FileReader();
            
            reader.onload = () => {
                const base64Data = btoa(reader.result);
                
                // Add to uploaded files with temporary ID
                this.uploadedFiles = [
                    ...this.uploadedFiles,
                    {
                        documentId: `temp_${Date.now()}_${Math.random()}`,
                        name: file.name,
                        base64Data: base64Data,
                        size: file.size,
                        isTemporary: true
                    }
                ];
                
                resolve({ success: true, fileName: file.name });
            };
            
            reader.onerror = () => {
                resolve({ success: false, fileName: file.name });
            };
            
            reader.readAsBinaryString(file);
        });
    }

    handleRemoveFile(event) {
        const docId = event.currentTarget.dataset.id;
        this.uploadedFiles = this.uploadedFiles.filter(f => f.documentId !== docId);
    }

    // -------------------------------
    // Sending
    // -------------------------------
    async handleSend() {
        if (!this.hasText && this.uploadedFiles.length === 0) return;

        this.isSending = true;
        this.lastError = null;

        const textarea = this.template.querySelector('textarea');
        let textValue = textarea?.value?.trim() || '';
        
        try {
            // Upload files and get public URLs
            const publicUrls = await this.uploadTemporaryFiles();
            
            // Add file links to message text
            if (publicUrls.length > 0) {
                const fileLinks = publicUrls.map(urlInfo => 
                    `📎 ${urlInfo.fileName}: ${urlInfo.url}`
                ).join('\n');
                
                textValue = textValue ? `${textValue}\n\n${fileLinks}` : fileLinks;
            }
            
            // Send message with embedded file links (no contentDocumentIds)
            await sendMessage({
                conversationId: this._conversationId,
                text: textValue,
                contentDocumentIds: []
            });

            await this.initializeForConversation();

            if (textarea) textarea.value = '';
            this.hasText = false;
            this.uploadedFiles = [];

        } catch (err) {
            this.lastError = 'Échec de l\'envoi: ' + (err?.message || 'erreur serveur');
        } finally {
            this.isSending = false;
        }
    }

    async uploadTemporaryFiles() {
        const publicUrls = [];
        const tempFiles = this.uploadedFiles.filter(f => f.isTemporary);

        if (tempFiles.length === 0) {
            return publicUrls;
        }

        for (const file of tempFiles) {
            try {
                const publicUrl = await uploadFileContent({
                    fileName: file.name,
                    base64Data: file.base64Data
                });
                
                publicUrls.push({
                    fileName: file.name,
                    url: publicUrl
                });
                
                console.log(`Uploaded ${file.name}, public URL: ${publicUrl}`);
            } catch (error) {
                console.error(`Failed to upload ${file.name}:`, error);
                throw new Error(`Failed to upload ${file.name}: ${error.message}`);
            }
        }

        return publicUrls;
    }

    // -------------------------------
    // Helpers
    // -------------------------------
    scrollToBottom() {
        const area = this.template.querySelector('.message-list');
        if (area) area.scrollTop = area.scrollHeight;
    }

    formatTime(dateVal) {
        const d = new Date(dateVal);
        return d.toLocaleTimeString('fr-FR', {
            hour: '2-digit',
            minute: '2-digit'
        });
    }

    get hasMessages() {
        return this.messages.length > 0;
    }

    get noMessagesText() {
        return this.lastError || 'Aucun message.';
    }

    // Explicit file download handler to prevent navigation routing errors
    handleFileClick(event) {
        event.preventDefault();
        event.stopPropagation();
        const url = event.currentTarget.dataset.url;
        if (url) {
            window.open(url, '_blank');
        }
    }
}