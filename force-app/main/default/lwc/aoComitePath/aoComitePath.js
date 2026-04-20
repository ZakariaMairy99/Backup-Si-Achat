import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

// Remplacez par le vrai nom API de votre champ
import PHASE_FIELD from '@salesforce/schema/Appel_Offres__c.Phase_Actuelle_Comite__c';

const FIELDS = [PHASE_FIELD];

export default class AoComitePath extends LightningElement {
    @api recordId;
    @track steps = [];

    // ⚠️ IMPORTANT: Ensure 'value' matches your Salesforce Picklist API Name exactly
    ALL_STEPS = [
        { label: 'Ouverture Technique', value: 'Ouverture Technique' },
        { label: 'Dépouillement Tech.', value: 'Dépouillement Technique' },
        { label: 'Ouverture Financière', value: 'Ouverture Financière' },
        { label: 'Dépouillement Fin.', value: 'Dépouillement Financier' },
        { label: 'Adjudication', value: 'Adjudication' },
        { label: 'Terminé', value: 'Terminé' } // Ensure API Name is 'Terminé' (with accent)
    ];

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredRecord({ error, data }) {
        if (data) {
            const currentPhase = getFieldValue(data, PHASE_FIELD);
            // Debugging: Check what Salesforce actually returns
            console.log('Current Phase form SF:', currentPhase); 
            this.calculateSteps(currentPhase);
        } else if (error) {
            console.error('Erreur chargement path', error);
        }
    }

    calculateSteps(currentValue) {
        // 1. Find where we are in the list
        const activeIndex = this.ALL_STEPS.findIndex(s => s.value === currentValue);
        const total = this.ALL_STEPS.length;

        this.steps = this.ALL_STEPS.map((step, index) => {
            let statusClass = '';
            let iconName = '';
            let isCompleted = false;
            let statusText = 'À venir';

            if (index < activeIndex) {
                // CASE 1: Past Steps -> ALWAYS Green
                statusClass = 'step completed';
                iconName = 'utility:check';
                isCompleted = true;
                statusText = 'Terminé';

            } else if (index === activeIndex) {
                // CASE 2: Current Step
                if (step.value === 'Terminé') {
                    // SPECIAL CASE: If we are at the final step, it means Success -> Green
                    statusClass = 'step completed';
                    iconName = 'utility:check';
                    isCompleted = true;
                    statusText = 'Terminé';
                } else {
                    // STANDARD CASE: We are working on this step -> Blue (Active)
                    statusClass = 'step active';
                    iconName = 'utility:clock';
                    isCompleted = false;
                    statusText = 'En cours';
                }

            } else {
                // CASE 3: Future Steps -> Gray
                statusClass = 'step future';
                iconName = 'utility:primitive_dot';
                isCompleted = false;
                // For the final 'Terminé' step, don't show 'À venir' when it's not reached
                statusText = (step.value === 'Terminé') ? '' : 'À venir';
            }

            return { 
                ...step, 
                class: `phase-item ${statusClass}`,
                icon: iconName,
                isCompleted: isCompleted,
                statusText: statusText,
                isFirst: index === 0,
                isLast: index === total - 1
            };
        });
    }
}