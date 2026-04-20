import { LightningElement, api, track } from 'lwc';
import getSummary from '@salesforce/apex/SoumissionSummaryController.getSummary';
import getDossierAccess from '@salesforce/apex/SoumissionSummaryController.getDossierAccess';

export default class DossierTab extends LightningElement {
    @api recordId;
    @api soumissionId;
    @api folder; 

    @track items = [];
    @track loading = false;
    isLocked = false;

    // FIX: Dynamic class logic must be in a getter
    get contentClass() {
        return this.isLocked ? 'blur-content' : '';
    }

    get effectiveId() { return this.recordId || this.soumissionId; }

    connectedCallback() { this.loadData(); }
    @api refresh() { this.loadData(); }

    async loadData() {
        if (!this.effectiveId) return;
        this.loading = true;
        try {
            const [access, dto] = await Promise.all([
                getDossierAccess({ soumissionId: this.effectiveId }),
                getSummary({ appelOffresId: null, soumissionId: this.effectiveId })
            ]);

            const f = (this.folder || '').toLowerCase();
            if (f === 'technique') this.isLocked = !access?.canViewTechnique;
            else if (f === 'financier') this.isLocked = !access?.canViewFinancier;
            else this.isLocked = false;

            const allItems = dto?.items || [];
            this.items = allItems
                .filter(it => this.matchesFolder(it, f))
                .map(it => this.enrichItem(it));

        } catch (error) {
            console.error('Error loading dossier:', error);
        } finally {
            this.loading = false;
        }
    }

    matchesFolder(item, currentFolder) {
        const itemFolder = (item.folder || '').toLowerCase();
        const itemName = (item.name || '').toLowerCase();
        if (!currentFolder || currentFolder === 'autre') {
            return !itemFolder || !['technique', 'financier', 'administratif'].includes(itemFolder);
        }
        return itemFolder.includes(currentFolder) || itemName.includes(currentFolder);
    }

    enrichItem(it) {
        const type = (it.inputType || '').toLowerCase();
        const isFile = type === 'file';
        const ext = isFile ? (it.contentExtension || (it.name || '').split('.').pop()) : '';
        
        let sizeStr = '';
        if (it.contentSize) {
            sizeStr = it.contentSize > 1000000 ? `${(it.contentSize/1000000).toFixed(1)} MB` : `${Math.round(it.contentSize/1024)} KB`;
        }

        let val = it.value;
        if (type === 'checkbox') val = (val === true || val === 'true' || val === 'Oui') ? 'Oui' : 'Non';

        const config = this.getIconSet(type, ext);

        return {
            ...it,
            id: it.name + Math.random(),
            isFile,
            hasSubfields: !!(it.subFieldAnswers && it.subFieldAnswers.length > 0),
            displayTitle: it.title || it.name || 'Document',
            displayValue: val,
            meta: isFile ? `${ext.toUpperCase()} • ${sizeStr}` : 'Saisie manuelle',
            iconName: config.icon,
            iconClass: `icon-box ${config.color}`,
            downloadUrl: isFile ? (it.downloadUrl || it.url) : null
        };
    }

    getIconSet(type, ext) {
        if (type === 'checkbox') return { icon: 'utility:check', color: 'blue' };
        if (type === 'file') {
            const e = (ext || '').toLowerCase();
            if (e === 'pdf') return { icon: 'doctype:pdf', color: 'red' };
            if (['xls','xlsx','csv'].includes(e)) return { icon: 'doctype:excel', color: 'green' };
            return { icon: 'doctype:attachment', color: 'slate' };
        }
        return { icon: 'utility: Knowledge', color: 'slate' };
    }
}