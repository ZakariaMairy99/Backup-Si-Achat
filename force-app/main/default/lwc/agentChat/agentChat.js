import { LightningElement, track } from 'lwc';
import initSession from '@salesforce/apex/AgentChatController.initSession';
import sendMessage from '@salesforce/apex/AgentChatController.sendMessage';

export default class AgentChat extends LightningElement {

    @track messages = [];
    @track inputText = '';
    @track isLoading = false;
    @track isOpen = false;

    sessionId = null;
    counter = 0;

    openChat() {
        this.isOpen = true;
        if (!this.sessionId) {
            this.startSession();
        }
    }

    closeChat() {
        this.isOpen = false;
    }

async startSession() {
    try {
        this.isLoading = true;
        // sessionId sera créé au premier message
        this.sessionId = '';
        this.addMessage('agent', 'Bonjour ! Comment puis-je vous aider ?');
    } catch(e) {
        this.addMessage('agent', 'Erreur de connexion.');
        console.error('Session error:', e);
    } finally {
        this.isLoading = false;
    }
}

    handleInput(event) {
        this.inputText = event.target.value;
    }

    handleKeyDown(event) {
        if (event.key === 'Enter') {
            this.sendMessage();
        }
    }
async sendMessage() {
    const text = this.inputText.trim();
    if (!text || this.isLoading) return;

    this.addMessage('user', text);
    this.inputText = '';
    this.isLoading = true;

    try {
        const result = await sendMessage({
            userMessage: text,
            sessionId: this.sessionId || ''
        });

        // Met à jour le sessionId pour la prochaine question
        if (result.sessionId) {
            this.sessionId = result.sessionId;
        }

        const response = result.response;

        // Détecte NAVIGATE_TO::
        if (response && response.includes('NAVIGATE_TO::')) {
            const match = response.match(/NAVIGATE_TO::(https?:\/\/[^\s"<]+)/);
            if (match && match[1]) {
                this.addMessage('agent', '✅ Je vous redirige...');
                setTimeout(() => {
                    window.location.href = match[1];
                }, 1500);
            }
        } else {
            this.addMessage('agent', response);
        }

    } catch(e) {
        this.addMessage('agent', 'Une erreur est survenue : ' + e.body?.message);
        console.error('Message error:', e);
    } finally {
        this.isLoading = false;
        this.scrollToBottom();
    }
}

    addMessage(type, text) {
        this.counter++;
        this.messages = [...this.messages, {
            id: this.counter,
            text: text,
            cssClass: `msg ${type}`
        }];
        this.scrollToBottom();
    }

    scrollToBottom() {
        setTimeout(() => {
            const body = this.refs.chatBody;
            if (body) body.scrollTop = body.scrollHeight;
        }, 100);
    }
}