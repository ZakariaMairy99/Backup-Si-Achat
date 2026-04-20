/**
 * @Author ELQOUSSI Doha
 * @Description : composant qui affiche tous les enregistrements à valider
 * @Source lwc006_LightningDataTable
 * @CreatedDate 26/03/2021
 */
import { LightningElement, track, wire, api } from 'lwc';
import getRecordsByObject from "@salesforce/apex/SM033_ManageRecordsToValidate.getRecords";


const COLUMNS = [
  {
    label: 'Nom',
    fieldName: 'Name',
    type: 'url',
    typeAttributes: {
      label: { fieldName: 'NameToDisplay' },
      target: '_blank'
    },
    sortable: true,
    initialWidth: 180
  },
  {
    label: 'Type',
    fieldName: 'RecordType.Name',
    type: 'text',
    sortable: 'true',
    initialWidth: 180
  },
  {
    label: 'Date de création',
    fieldName: 'CreatedDate',
    type: 'date-local',
    sortable: 'true',
    initialWidth: 280
  }
];
export default class Lwc0013_ElementToValidate extends LightningElement {
  @track hasRecordsToValidate;
  @track data;
  @track currentData;
  @api columns = COLUMNS;
  @track sortBy;
  @track sortDirection;
  @track change = false;
  @track totalRecord;
  @track currentPage;
  @track page = 1;
  @track from = 1;
  @track to;
  @track perpage = 8;
  @track startIndex;
  @track endIndex;
  @track pages = [];
  set_size = 5;
  @track pageNumber = 1;



  @track items = [{ value: 'Account', label: 'Fournisseur' }, { value: 'PurchaseOrder__c', label: 'Demande d\'achat' }, { value: 'Reception__c', label: 'Réception' }, { value: 'Invoice__c', label: 'Facture' }, { value: 'Contrat__c', label: 'Contrat' }, { value: 'TechnicalPayment__c', label: 'Paiement technique' }];
  connectedCallback() {
    this.GetCurrentRecords();

  }
  renderedCallback() {
    this.renderButtons();
  }
  renderButtons = () => {
    this.template.querySelectorAll('button').forEach((but) => {
      but.style.backgroundColor = this.page === parseInt(but.dataset.id, 10) ? '#005fb2' : 'white';
      but.style.color = this.page === parseInt(but.dataset.id, 10) ? 'white' : 'black';
    });
  }

  get pagesList() {
    let mid = Math.floor(this.set_size / 2) + 1;
    if (this.page > mid) {
      return this.pages.slice(this.page - mid, this.page + mid - 1);
    }
    return this.pages.slice(0, this.set_size);
  }

  pageData = () => {
    console.log('test pageData');
    let page = this.page;
    let perpage = this.perpage;
    this.startIndex = (page * perpage) - perpage;
    this.from = this.startIndex + 1;
    this.endIndex = (page * perpage) > this.totalRecord ? this.totalRecord : page * perpage;
    this.to = this.endIndex;
    this.totalPages = this.pages.length;
    console.log('test data slice' + JSON.stringify(this.data.slice(this.startIndex, this.endIndex)));
    return this.data.slice(this.startIndex, this.endIndex);;


  }
  setPages = (data) => {
    console.log(' inside setPages ' + JSON.stringify(data));

    let numberOfPages = Math.ceil(data.length / this.perpage);
    for (let index = 1; index <= numberOfPages; index++) {
      this.pages.push(index);
    }
    console.log('pages' + JSON.stringify(this.pages));

  }
  get hasPrev() {
    return this.page <= 1;
  }
  get hasNext() {

    return this.page >= this.pages.length
  }
  onNext = () => {
    ++this.page;
  }
  onPrev = () => {
    --this.page;
  }
  onPageClick = (e) => {
    this.page = parseInt(e.target.dataset.id, 10);
  }
  get currentPageData() {
    return this.pageData();
  }

  handleSortdata(event) {
    let sortbyField = event.detail.fieldName;
    // field name
    if(sortbyField == 'Name'){
      this.sortBy = 'NameToDisplay';
    }else{
      this.sortBy = event.detail.fieldName;
    }

    // sort direction
    this.sortDirection = event.detail.sortDirection;

    // calling sortdata function to sort the data based on direction and selected field
    this.sortData(this.sortBy, this.sortDirection);
    this.sortBy = sortbyField;
  }
  sortData(fieldname, direction) {
    // serialize the data before calling sort function
    let parseData = this.data;
    console.log('SORTDATA 1' + parseData);
    // Return the value stored in the field
    let keyValue = (a) => {
      return a[fieldname];
    };

    // cheking reverse direction 
    let isReverse = direction === 'asc' ? 1 : -1;
    //console.log('sorted' + isReverse);

    // sorting data 
    parseData.sort((x, y) => {
      x = keyValue(x) ? keyValue(x) : ''; // handling null values
      y = keyValue(y) ? keyValue(y) : '';
      console.log('parsedata' + JSON.stringify(parseData));
      // sorting values based on direction
      return isReverse * ((x > y) - (y > x));
    });

    // set the sorted data to data table data
    console.log('parsedata1' + JSON.stringify(parseData));
    this.data = parseData;
  }
  GetCurrentRecords() {
    getRecordsByObject()
      .then((data) => {
        if (data && data.length > 0) {
          this.hasRecordsToValidate = true;
          let index = 0;
          this.totalRecord = data.length;
          for (index = 0; index < data.length; index++) {
            data[index]['NameToDisplay'] = data[index]['Name'] != undefined ? data[index]['Name'] : "";
            data[index]['Name'] = '/' + data[index]['Id'];
            data[index]['RecordType.Name'] = data[index]['RecordType'] != undefined ? data[index]['RecordType'].Name : '';
           // data[index]['CreatedDate'] = new Date(data[index]['CreatedDate']);
           console.log('test createdDate '+new Date(data[index]['CreatedDate']));
            
          }
          console.log(JSON.stringify(data));
          this.data = data;
          this.setPages(data);
        }
        else {
          this.change = true;
        }
      })
      .catch((error) => {
        if (error) {
          console.log("GetCurrentRecords " + (error));
        }
      });
  }

}