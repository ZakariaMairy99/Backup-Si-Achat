import { LightningElement, api, track } from 'lwc';
import getCommissionsByMonth from '@salesforce/apex/AgendaAOController.getCommissionsByMonth';
import getCommitteeDetails from '@salesforce/apex/AgendaAOController.getCommitteeDetails';
import { NavigationMixin } from 'lightning/navigation';

export default class AgendaAO extends NavigationMixin(LightningElement) {
    @api recordId;
    
    @track currentDate = new Date();
    @track calendarDays = [];
    @track isLoading = true;
    @track allEvents = [];

    // Filter State
    @track filters = {
        aoId: '', 
        type: '',
        status: ''
    };

    // Modal State
    @track showModal = false;
    @track isModalLoading = false;
    @track selectedEvent = {};
    @track selectedEventDetail = { comite: { Appel_Offres__r: {} }, members: [] };

    weekDays = ['Dim', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'];

    get typeOptions() {
        return [
            { label: 'Tous les types', value: '' },
            { label: 'Technique', value: 'technique' },
            { label: 'Financier', value: 'financier' },
            { label: 'Adjudication', value: 'adjudication' }
        ];
    }

    get statusOptions() {
        return [
            { label: 'Tous les statuts', value: '' },
            { label: 'Planifiée', value: 'Planifiée' },
            { label: 'En cours', value: 'En cours' },
            { label: 'Clôturée', value: 'Clôturée' },
            { label: 'Terminée', value: 'Terminée' }
        ];
    }

    get currentMonthName() {
        return this.currentDate.toLocaleString('fr-FR', { month: 'long' });
    }
    
    get currentYear() { return this.currentDate.getFullYear(); }

    connectedCallback() {
        this.fetchEvents();
    }

    async fetchEvents() {
        this.isLoading = true;
        try {
            const month = this.currentDate.getMonth() + 1;
            const year = this.currentDate.getFullYear();

            const result = await getCommissionsByMonth({ 
                month: month, 
                year: year, 
                aoId: this.recordId 
            });
            
            this.allEvents = result.map(e => ({...e, isVisible: true}));
            this.applyFilters(); 

        } catch (error) {
            console.error('Error fetching agenda:', error);
        } finally {
            this.isLoading = false;
        }
    }

    // --- FILTER HANDLERS ---
    handleLookupChange(event) {
        const selectedId = event.detail.value;
        this.filters.aoId = Array.isArray(selectedId) ? selectedId[0] : selectedId;
        this.applyFilters();
    }

    handleFilterChange(event) {
        const field = event.target.dataset.filter;
        this.filters[field] = event.detail.value;
        this.applyFilters();
    }

    clearFilters() {
        this.filters = { aoId: '', type: '', status: '' };
        const combos = this.template.querySelectorAll('lightning-combobox');
        combos.forEach(box => { box.value = ''; });
        const lookup = this.template.querySelector('[data-id="aoLookup"]');
        if (lookup) lookup.value = null; 
        this.applyFilters();
    }

    applyFilters() {
        this.allEvents = this.allEvents.map(event => {
            let matchesAO = true;
            let matchesType = true;
            let matchesStatus = true;

            if (this.filters.aoId) {
                if (event.aoId !== this.filters.aoId) matchesAO = false;
            }
            if (this.filters.type) {
                const rt = (event.recordTypeDevName || '').toLowerCase();
                if (!rt.includes(this.filters.type.toLowerCase())) matchesType = false;
            }
            if (this.filters.status) {
                if (event.status !== this.filters.status) matchesStatus = false;
            }
            return { ...event, isVisible: (matchesAO && matchesType && matchesStatus) };
        });
        this.generateCalendar();
    }

    generateCalendar() {
        const year = this.currentDate.getFullYear();
        const month = this.currentDate.getMonth();
        const firstDayOfMonth = new Date(year, month, 1);
        const lastDayOfMonth = new Date(year, month + 1, 0);
        
        const days = [];
        
        const startDayOfWeek = firstDayOfMonth.getDay(); 
        for (let i = startDayOfWeek - 1; i >= 0; i--) {
             days.push({ id: `prev-${i}`, dayNumber: '', classNames: 'day-cell other-month', events: [] });
        }

        for (let i = 1; i <= lastDayOfMonth.getDate(); i++) {
            const mo = (month + 1).toString().padStart(2, '0');
            const da = i.toString().padStart(2, '0');
            const dateKey = `${year}-${mo}-${da}`;
            
            const dayEvents = this.allEvents.filter(e => e.dayKey === dateKey); 
            const today = new Date();
            const isToday = (today.getFullYear() === year && today.getMonth() === month && today.getDate() === i);

            days.push({
                id: dateKey,
                dayNumber: i,
                classNames: `day-cell ${isToday ? 'today' : ''}`,
                events: dayEvents
            });
        }

        const remainingCells = 42 - days.length; 
        for (let i = 1; i <= remainingCells; i++) {
             days.push({ id: `next-${i}`, dayNumber: '', classNames: 'day-cell other-month', events: [] });
        }
        this.calendarDays = days;
    }

    previousMonth() {
        this.currentDate = new Date(this.currentDate.setMonth(this.currentDate.getMonth() - 1));
        this.fetchEvents();
    }

    nextMonth() {
        this.currentDate = new Date(this.currentDate.setMonth(this.currentDate.getMonth() + 1));
        this.fetchEvents();
    }

    refreshData() { this.fetchEvents(); }

    handleEventClick(event) {
        event.stopPropagation();
        const eventId = event.currentTarget.dataset.id;
        this.selectedEvent = this.allEvents.find(e => e.Id === eventId);
        this.showModal = true;
        this.isModalLoading = true;
        this.selectedEventDetail = { comite: { Appel_Offres__r: {} }, members: [] };

        getCommitteeDetails({ comiteId: eventId })
            .then(result => { this.selectedEventDetail = result; })
            .catch(error => console.error(error))
            .finally(() => { this.isModalLoading = false; });
    }

    closeModal() { this.showModal = false; }

    // --- NAVIGATION HANDLERS ---
    
    navigateToRecord() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.selectedEvent.Id,
                objectApiName: 'Commission_Ouverture__c',
                actionName: 'view'
            }
        });
    }

    // NEW: Handle clicking AO Name in Modal
    navigateToAO(event) {
        event.preventDefault(); // Stop anchor from reloading page
        if(this.selectedEventDetail?.comite?.Appel_Offres__c) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.selectedEventDetail.comite.Appel_Offres__c,
                    objectApiName: 'Appel_Offres__c',
                    actionName: 'view'
                }
            });
        }
    }

    get modalHeaderClass() {
        if (!this.selectedEvent.cssClass) return 'slds-modal__header';
        if (this.selectedEvent.cssClass.includes('tech-gradient')) return 'slds-modal__header header-tech';
        if (this.selectedEvent.cssClass.includes('fin-gradient')) return 'slds-modal__header header-fin';
        if (this.selectedEvent.cssClass.includes('adj-gradient')) return 'slds-modal__header header-adj';
        return 'slds-modal__header header-neutral';
    }

    get selectedEventFormattedDate() {
        if (!this.selectedEventDetail.comite || !this.selectedEventDetail.comite.Date_Seance__c) return '';
        return new Date(this.selectedEventDetail.comite.Date_Seance__c).toLocaleString('fr-FR', {
            dateStyle: 'full', timeStyle: 'short'
        });
    }
}