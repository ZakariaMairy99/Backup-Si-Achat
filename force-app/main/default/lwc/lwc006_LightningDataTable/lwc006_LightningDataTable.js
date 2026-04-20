/**
 * @Author ZOUAQ Laila
 * @Description : The component that shows a versions of a specific contract- copied from 
 * @Source //https://github.com/Sarveshgithub/sfdc-lwc-lightning-datatable
 * @CreatedDate 21/07/2020
 */
import { LightningElement, wire, track, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import getRecords from "@salesforce/apex/LwcLightningDataTableController.getRecords";
import countRecords from "@salesforce/apex/LwcLightningDataTableController.countRecords";
import GetFieldSet from "@salesforce/apex/LwcLightningDataTableController.getFieldSet";
import { updateRecord } from "lightning/uiRecordApi";



export default class Lwc006_LightningDataTable extends NavigationMixin(LightningElement) {
  // Public Property
  @api recordId;
  @api objectName;
  @api FieldSet;
 

  // Private Property
  @track data;
 
  @track totalRows = 0;
  @track error;
  @track columns;
  
  @track  totalPages;
  @track  totalRecord;
  @track  slicedData;
  @track  currentPage;
  @track page = 1;
  @track from = 1;
  @track to;
  @track perpage = 5;
  @track startIndex ;
  @track endIndex ;
  @track pages = [];
  set_size = 5;
  @track sortBy;
  @track sortDirection;

 
  
  async connectedCallback() {
    console.log(' async connectedCallback');
    if (this.FieldSet != null && this.FieldSet != undefined) {
      // get fieldset
      this.GetJsonFieldSet();

    }  
    this.fetchRecords();
    this.totalRecord = await countRecords({ recordId: this.recordId ,objectName:this.objectName});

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
      let page = this.page;
      let perpage = this.perpage;
       this.startIndex = (page * perpage) - perpage; 
       this.from=this.startIndex+1;
      this.endIndex = (page * perpage)>this.totalRecord ? this.totalRecord :page * perpage  ;
       this.to=this.endIndex;
      this.totalPages=this.pages.length;
      return this.data.slice( this.startIndex,  this.endIndex);

  }
    setPages = (data) => {
      console.log(' inside setPages '+JSON.stringify(data));

        let numberOfPages = Math.ceil(data.length / this.perpage);
        for (let index = 1; index <= numberOfPages; index++) {
            this.pages.push(index);
        }
        console.log('pages'+JSON.stringify(this.pages));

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

  fetchRecords() {
    getRecords({ recordId: this.recordId , objectName:this.objectName })
      .then((data) => {
        if (data) {
        //after getting the list of contracts, we put in the key 'NameToDisplay' the name of the contract , and in the name we put the Url  because 
        // since the name's type is Url so its considered as an Url
        let index=0;
          for (index = 0; index < data.length; index++) {        
            console.log(data[index]);
            data[index]['NameToDisplay']=data[index]['Name'];
            data[index]['Name']='/lightning/r/'+this.objectName+'/' + data[index]['Id'] + '/view';
            // if its the current record we change the style
            if(data[index]['Id'] ==this.recordId)             
              data[index]['customCssClass'] = 'GreyRow';
            if(this.objectName=='Invoice__c'){          
              data[index]['Contract__r.Name']=data[index]['Contract__r'] !=null ? data[index]['Contract__r'].Name :"";
              data[index]['Contract__r.ContractVersionNumber__c']=data[index]['Contract__r'].ContractVersionNumber__c !=null ? data[index]['Contract__r'].ContractVersionNumber__c :"";
              data[index]['Supplier__r.Name']=data[index]['Supplier__r'] !=null ? data[index]['Supplier__r'].Name :"";
              data[index]['RecordType.Name']=data[index]['RecordType'] !=null ? data[index]['RecordType'].Name :"";
              //data[index]['PaymentMethod__c']=data[index]['PaymentMethod__c'] !=null ? data[index]['PaymentMethod__c'].Name :"";
              
            }
           

        }
       this.data =data;
       console.log(' fetching records  ', JSON.stringify( this.data));
        console.log(' setPages');
       this.setPages(this.data);

       // **** Add custom CSS style code on page(document) for dataTable****  
       let dataTableGlobalStyle = document.createElement('style');
       dataTableGlobalStyle.innerHTML = `
                                       .GreyRow{
                                         background-color:#EAECEE; 
                                         font-weight:bold !important  
                                       }                                      
                                       `;
       document.head.appendChild(dataTableGlobalStyle);

    
        }
      })
      .catch((error) => {
        if (error) {
          console.log("getRecords "+(error));
        }
      });
      
  }
// Get fielset 
  GetJsonFieldSet(){
    console.log('GetFieldSet');
    GetFieldSet({ sObjectName: this.objectName,fieldSetName: this.FieldSet })
    .then((data) => {
      if (data) {
        console.log('data '+ JSON.stringify(data));

        this.columns=(JSON.parse(data));
      }
    })
    .catch((error) => {
      if (error) {
       
        console.log("GetFieldSet "+(error));
      }
    });
  }
 


  RefreshTable(event){
        console.log('refresh');
    const promises=this.data.map(d=>updateRecord(d));
    Promise.all(promises).then(result =>{
      console.log('Success');
    }).catch(error=>{
      console.log("RefreshTable "+JSON.stringify(error));

    });

  }

  handleSortdata(event) {

    // field name
    this.sortBy = event.detail.fieldName;
    // sort direction
    this.sortDirection = event.detail.sortDirection;

    // calling sortdata function to sort the data based on direction and selected field
    this.sortData(event.detail.fieldName, event.detail.sortDirection);
}

  sortData(fieldname, direction) {
      // serialize the data before calling sort function
    //  let parseData = JSON.parse(JSON.stringify(this.data.slice( this.startIndex,  this.endIndex)));
      let parseData = this.data;
      // Return the value stored in the field
      let keyValue = (a) => {
          return a[fieldname];
      };

      // cheking reverse direction 
      let isReverse = direction === 'asc' ? 1: -1;

      // sorting data 
      parseData.sort((x, y) => {
          x = keyValue(x) ? keyValue(x) : ''; // handling null values
          y = keyValue(y) ? keyValue(y) : '';
          // sorting values based on direction
          return isReverse * ((x > y) - (y > x));
      });

      // set the sorted data to data table data
      this.data = parseData;


  }

}