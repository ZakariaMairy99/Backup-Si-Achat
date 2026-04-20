import { LightningElement, api, track } from 'lwc';
import { FlowNavigationNextEvent, FlowNavigationBackEvent, FlowAttributeChangeEvent } from 'lightning/flowSupport';

export default class IndigoCriteriaScreen extends LightningElement {
    // Inputs from Flow (Strings containing JSON list of options)
    @api jsonCostCenter;
    @api jsonFamille;
    @api jsonEntite;
    @api jsonDept;

    // Parsed Options
    @track optionsCostCenter = [];
    @track optionsFamille = [];
    @track optionsEntite = [];
    @track optionsDept = [];

    // Selected Values (Outputs to Flow)
    @api valCostCenter;
    @api valFamille;
    @api valEntite;
    @api valDept;

    connectedCallback() {
        this.optionsCostCenter = this.parseJson(this.jsonCostCenter);
        this.optionsFamille = this.parseJson(this.jsonFamille);
        this.optionsEntite = this.parseJson(this.jsonEntite);
        this.optionsDept = this.parseJson(this.jsonDept);
    }

    parseJson(val) {
        try { return JSON.parse(val); } catch(e) { return []; }
    }

    handleChange(event) {
        const field = event.target.name;
        const value = event.detail.value;

        if (field === 'costCenter') this.valCostCenter = value;
        if (field === 'familleAchat') this.valFamille = value;
        if (field === 'entite') this.valEntite = value;
        if (field === 'dept') this.valDept = value;

        // Update Flow variables
        this.dispatchEvent(new FlowAttributeChangeEvent('valCostCenter', this.valCostCenter));
        this.dispatchEvent(new FlowAttributeChangeEvent('valFamille', this.valFamille));
        this.dispatchEvent(new FlowAttributeChangeEvent('valEntite', this.valEntite));
        this.dispatchEvent(new FlowAttributeChangeEvent('valDept', this.valDept));
    }

    handleNext() { this.dispatchEvent(new FlowNavigationNextEvent()); }
    handleBack() { this.dispatchEvent(new FlowNavigationBackEvent()); }
}