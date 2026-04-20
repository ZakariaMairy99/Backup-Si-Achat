import { LightningElement, wire, api } from "lwc";
import { getRecord } from "lightning/uiRecordApi";
import { CurrentPageReference } from "lightning/navigation";

export default class Lwc016_kpiCards extends LightningElement {
  @api kpiConfig = [];
  @api objectApiName;

  recordId;
  recordData;
  error;
  isLoading = true;

  @wire(CurrentPageReference)
  setPageRef(pageRef) {
    if (pageRef?.state?.c__recordId) {
      this.recordId = pageRef.state.c__recordId;
    } else if (pageRef?.attributes?.recordId) {
      this.recordId = pageRef.attributes.recordId;
    }
  }

  connectedCallback() {
    if (typeof this.kpiConfig === "string") {
      try {
        this.kpiConfig = JSON.parse(this.kpiConfig);
      } catch (e) {
        this.kpiConfig = [];
      }
    }
  }

  @wire(getRecord, { recordId: "$recordId", fields: "$fieldsToFetch" })
  wiredRecord({ error, data }) {
    if (data) {
      this.recordData = data;
      this.error = undefined;
      this.isLoading = false;
    } else if (error) {
      this.error = error;
      this.recordData = undefined;
      this.isLoading = false;
    }
  }

  getObjectPrefix() {
    return (this.objectApiName + ".") || "";
  }

  get needsCurrencyIsoCode() {
    return (this.kpiConfig || []).some((k) => (k?.unite || "") === "AUTO_CURRENCY");
  }

  get fieldsToFetch() {
    if (!this.kpiConfig?.length) return [];

    const prefix = this.getObjectPrefix();
    const fields = this.kpiConfig.map((kpi) => `${prefix}${kpi.champs}`);

    if (this.needsCurrencyIsoCode) {
      const curField = `${prefix}CurrencyIsoCode`;
      if (!fields.includes(curField)) fields.push(curField);
    }

    return fields;
  }

  get currencyIsoCode() {
    const fields = this.recordData?.fields;
    return fields?.CurrencyIsoCode?.value || "";
  }

  get kpiList() {
    if (!this.recordData || !this.kpiConfig) return [];

    return this.kpiConfig.map((kpi, index) => {
      const fieldApiName = `${this.getObjectPrefix()}${kpi.champs}`;
      const value = this.getFieldValue(fieldApiName, kpi.decimales);

      const unitCfg = kpi.unite || "";
      const unit = unitCfg === "AUTO_CURRENCY" ? (this.currencyIsoCode || "") : unitCfg;

      const color = kpi.couleur || "#F5A623";

      return {
        id: index,
        label: kpi.Label || "",
        icon: kpi.Icon || "",
        value: value,
        unit: unit,
        couleur: color,
        shineStyle: `--shine-color: ${color}`,
        valueStyle: `color: ${color}`
      };
    });
  }

  getFieldValue(fieldApiName, decimales = 0) {
    try {
      const parts = fieldApiName.split(".");
      const fieldName = parts[parts.length - 1];

      const fields = this.recordData?.fields;
      if (!fields || !fields[fieldName]) return "0";

      const rawValue = fields[fieldName].value;
      if (rawValue === null || rawValue === undefined) return "0";

      const asNumber = typeof rawValue === "number" ? rawValue : Number(rawValue);

      if (!Number.isNaN(asNumber)) {
        if (asNumber === 0) return "0";

        return new Intl.NumberFormat("fr-FR", {
          minimumFractionDigits: decimales < 2 ? decimales : 2,
          maximumFractionDigits: decimales
        }).format(asNumber);
      }

      return String(rawValue);
    } catch (e) {
      return "0";
    }
  }
}