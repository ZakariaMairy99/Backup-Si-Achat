/**
* @author ANISS MBARKI
* @date Création 30/06/2020
* @date Modification 06/07/2020
* @description lwc to handle lookup field in custom dataTable 
*/
import lookUp from '@salesforce/apex/LookupController.lookUp';//methode apex in LookupController Class
import { api, LightningElement, track, wire } from 'lwc';

export default class LookupLwc extends LightningElement {

    @api valueId;
    @api objName;
    @api iconName;
    @api labelName;
    @api readOnly = false;
    @api filters = '';
    @api uniqueKey;
    @api placeholder = 'Search';
    @api displayFields = 'Name';
    @api displayFormat;
    @api isSelected;//ttt
    @api applyForAll = false ;//ttt

    objLabelName;

    @track label;
    @track options; //lookup values
    @track isValue;// si false on va afficher l'input de recherche .. si il est true on va afficher l'input de recherche remlie de valeur selectionne

    searchTerm;
    href;

    //css
    @track boxClass = 'slds-combobox slds-dropdown-trigger slds-dropdown-trigger_click slds-has-focus';//not used
    @track inputClass = '';

    /**KARAM Add */
    @track showDropDown = true;

    get cssDropDown() {
        return this.showDropDown ? 'slds-dropdown slds-visible' : 'slds-dropdown slds-hidden';
    }

    handleLoseFocus() {
        console.error('handleLoseFocus');
        setTimeout(() => { this.showDropDown = false;}, 300);
    }
    /**KARAM end */

    //done
    connectedCallback() {
        //console.log('-----------------connectedCallback-----------------');
        //this.defaultValue = this.valueId;
        if (!this.displayFormat) {
            let splitFields = this.displayFields.split(',');
            this.displayFormat = splitFields[0];
        }
    }

    //done
    renderedCallback() {
        //console.log('-----------------------------renderedCallback()------------------------');
        //pour changer le nom de l'api d'un objet 
        //exmpl : CentreDeCout__c ==>  "CentreDeCout"
        //exmpl : Centre_Cout__c ==> "Centre Cout" 
        //exmpl : Account ==> "Account" 
        if (this.objName) {
            let temp = this.objName;
            if (temp.includes('__c')) {
                let newObjName = temp.replace(/__c/g, "");
                if (newObjName.includes('_')) {
                    let vNewObjName = newObjName.replace(/_/g, " ");
                    this.objLabelName = vNewObjName;
                } else {
                    this.objLabelName = newObjName;
                }

            } else {
                this.objLabelName = this.objName;
            }
        }
        //console.log('this.objLabelName--> ' + this.objLabelName);//return account...
    }

    //done
    //Used for creating Record End
    @wire(lookUp, { searchTerm: '$searchTerm', objectName: '$objName', filters: '$filters', fields: '$displayFields' })
    wiredRecords({ error, data }) {
        if (data) {
            //console.error('--------------------wiredRecords: options results--------------------------');
            this.error = undefined;
            this.options = [];
            data.forEach(item => {
                let option = { ...item };
                option.label = this.generateLabel(option);
                this.options.push(option);
            });
            //console.log(JSON.stringify(this.options));
        } else if (error) {
            this.error = error;
        }
    }

    //we will use it in obtain of selected records
    @wire(lookUp, { recordId: '$valueId', objectName: '$objName', fields: '$displayFields' })
    wiredDefault({ error, data }) {
        if (data) {
            if (this.valueId) {
                this.selectItem(data[0]);
                this.options = undefined;
            }
        } else if (error) {
            this.error = error;
        }
    }

    //done
    handleClick(event) {//si on clique sur l'input de recherche il va declencher cette funct
        let searchText = event.target.value;
        this.showDropDown = true;
        this.searchTerm = null;
        setTimeout(() => { this.searchTerm = searchText; }, 1);
        console.error('click');

        this.inputClass = 'slds-has-focus';
    }


    handleCheckBox(event) {//ttt
        this.template.querySelector('[data-id="focusId"]').focus();
        setTimeout(() => { this.showDropDown = true;}, 300);
        this.applyForAll = event.target.checked;
        console.error('click check box '+this.applyForAll);

    }

    //done
    onSelect(event) {
        console.error("--------------------onSelect------------------"+this.applyForAll);
        let ele = event.currentTarget;
        let selectedId = ele.dataset.id;
        let key = this.uniqueKey;
        let objName = this.objName;
        let applyForAll = this.applyForAll;
        //console.log("selectedId------ " + selectedId);//option id in html a sa valur d'id
        //console.log("key------ " + key);//parent selected Id
        console.error("onSelect lookup.js");
        this.dispatchEvent(new CustomEvent('valueselect', {
            composed: true,
            bubbles: true,
            cancelable: true,
            detail: {
                data: { selectedId, key, objName ,applyForAll },
            }
        }));

        this.options.forEach(option => {
            if (option.Id === selectedId) {
                this.selectItem(option);
            }
        });
    }

    //done
    selectItem(record) {
        //show selection value on screen
        this.label = this.generateLabel(record);//ce q'on voit apres la selection d'un option lookup
        this.href = '/' + record.Id;
        this.isValue = true;
        this.options = undefined;
        this.applyForAll = false;//ttt
    }

    //done
    generateLabel(record) {
        //console.log('record', record);
        let label = this.displayFormat;
        let splitFields = this.displayFields.split(',');
        splitFields.forEach(field => {
            field = field.trim();
            let value;

            //logic to handle relationhships in queries
            if (field.indexOf('.') > -1) {
                let splitRelations = field.split('.');
                splitRelations.forEach(item => {
                    value = (value ? value[item] : record[item]);
                });
            } else {
                value = record[field];
            }
            label = label.replace(field, value);
        });
        return label;
    }

    //done
    onChange(event) {//si on ecrit sur l'input de recherche il va déclencher cette funct
        console.error('onChange');
        this.searchTerm = event.target.value;
    }

    //done
    handleRemovePill() {//si on veut supprimer le choix qu'on a fait dans le loocup field
        this.isValue = false;
        this.valueId = '';
        let selectedId = '';
        let key = this.uniqueKey;
        let objName = this.objName;
        this.dispatchEvent(new CustomEvent('valueselect', {
            composed: true,
            bubbles: true,
            cancelable: true,
            detail: {
                data: { selectedId, key, objName },
            }
        }));
    }
    

    redirectTo(event) {
        setTimeout(() => { 
            if(this.isValue == false){
            }
            else{
                window.open(this.href, '_blank');
            }
        }, 2);
    }
}