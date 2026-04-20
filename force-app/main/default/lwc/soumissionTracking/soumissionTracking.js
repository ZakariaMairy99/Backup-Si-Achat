import { LightningElement, api, wire } from 'lwc';
import getSubmissionStatus from '@salesforce/apex/soumissionTrackingController.getSubmissionStatus';

export default class SoumissionTracking extends LightningElement {

    @api recordId;
    trackingData;
    error;
    isLoading = true;

    // ── Wire (inchangé) ────────────────────────────────────────────────────
    @wire(getSubmissionStatus, { submissionId: '$recordId' })
    wiredStatus({ error, data }) {
        this.isLoading = true;
        if (data || error) {
            this.isLoading = false;
        }
        if (data) {
            this.trackingData = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.trackingData = undefined;
        } else if (!data && !error) {
            this.isLoading = false;
            this.trackingData = undefined;
        }
    }

    // ── stepList — logique originale + ajouts stepDate / badgeClass / itemClass ──
    get stepList() {
        if (!this.trackingData?.steps) return [];

        return this.trackingData.steps.map(s => {
            const isDone   = s.status === 'termine';
            const isActive = s.status === 'en-cours';

            // ── itemClass (ancienne logique + noms CSS du nouveau design) ──
            let itemClass  = isDone   ? 'step done'
                           : isActive ? 'step active'
                           :            'step pending';

            // ── badgeClass aligné sur le nouveau CSS ──
            let badgeClass = isDone   ? 'step-badge done'
                           : isActive ? 'step-badge active'
                           :            'step-badge pending';

            // ── statusText (inchangé dans la logique) ──
            let statusText = isDone   ? 'Terminé'
                           : isActive ? 'En cours'
                           :            'En attente';

            // ── stepDate (nouveau — date affichée sous le label) ──
            let stepDate = '—';
            if (isDone && s.completedDate) {
                stepDate = this._formatDate(s.completedDate);
            } else if (isActive && s.startDate) {
                stepDate = `Depuis ${this._formatDate(s.startDate)}`;
            } else if (!isDone && !isActive && s.estimatedDate) {
                stepDate = `Estimé ${this._formatDate(s.estimatedDate)}`;
            }

            return {
                ...s,
                itemClass,
                badgeClass,
                statusText,
                stepDate,
                // iconName conservé pour compatibilité (non affiché en CSS-only)
                iconName: isDone ? 'utility:check' : isActive ? 'utility:spinner' : 'utility:record',
            };
        });
    }

    // ── statsText (inchangé) ───────────────────────────────────────────────
    get statsText() {
        if (!this.trackingData?.steps) return '0/0 étape';
        const done  = this.trackingData.steps.filter(s => s.status === 'termine').length;
        const total = this.trackingData.steps.length;
        return `${done}/${total} étapes terminées`;
    }

    // ── progressStyle — adapté pour le rail horizontal du nouveau design ──
    // Retourne une valeur CSS width compatible avec rail-fill.
    get progressStyle() {
        if (!this.trackingData?.steps) return 'width:0%';

        const total      = this.trackingData.steps.length;
        const done       = this.trackingData.steps.filter(x => x.status === 'termine').length;
        const currentIdx = this.trackingData.steps.findIndex(x => x.status === 'en-cours');

        let pct = 0;
        if (currentIdx !== -1) {
            pct = (currentIdx / (total - 1)) * 100;
        } else if (done === total) {
            pct = 100;
        } else if (done > 0) {
            pct = ((done - 1) / (total - 1)) * 100;
        }

        // Format compatible avec rail-fill : "width: calc((100% - 46px) * X / 100)"
        return `width: calc((100% - 46px) * ${pct} / 100)`;
    }

    // ── currentStepLabel — nouveau, pour le callout ─────────────────────
    get currentStepLabel() {
        if (!this.trackingData?.steps) return '';
        const active = this.trackingData.steps.find(s => s.status === 'en-cours');
        if (!active) {
            // Si tout est terminé, afficher la dernière étape
            const lastDone = [...(this.trackingData.steps)]
                .reverse()
                .find(s => s.status === 'termine');
            return lastDone ? `${lastDone.label} — Terminé` : 'Processus non démarré';
        }
        const since = active.startDate
            ? ` — Depuis le ${this._formatDate(active.startDate)}`
            : '';
        return `${active.label}${since}`;
    }

    // ── Utilitaire date ────────────────────────────────────────────────────
    _formatDate(isoString) {
        if (!isoString) return '—';
        return new Date(isoString).toLocaleDateString('fr-FR', {
            day: 'numeric', month: 'long', year: 'numeric'
        });
    }
}