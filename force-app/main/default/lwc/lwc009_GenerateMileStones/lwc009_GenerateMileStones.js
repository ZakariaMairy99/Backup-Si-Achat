import { LightningElement, track, wire, api } from 'lwc';
import getMileStoneById from '@salesforce/apex/GenerateMileStoneController.getMileStoneById';
import getManuallyCreatedMileStoneById from '@salesforce/apex/GenerateMileStoneController.getManuallyCreatedMileStoneById';
import getFieldSet from "@salesforce/apex/GenerateMileStoneController.getFieldSet";
import generateMileStones from "@salesforce/apex/GenerateMileStoneController.GenerateMileStones";
import getContractById from "@salesforce/apex/GenerateMileStoneController.getContractById";
import replaceMilestones from "@salesforce/apex/GenerateMileStoneController.replaceMilestones";
import deleteExistingdMilestones from "@salesforce/apex/GenerateMileStoneController.deleteExistingdMilestones";
import countAllMilestones from "@salesforce/apex/GenerateMileStoneController.countAllMilestones";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import MilestoneGeneratedSuccessfully from '@salesforce/label/c.MilestoneGeneratedSuccessfully';
import MilestoneGeneratedUnsuccessfully from '@salesforce/label/c.MilestoneGeneratedUnsuccessfully';
import NoMilestoneFound from '@salesforce/label/c.NoMilestoneFound';
import 	EndDateGreaterThanExpirationDate from '@salesforce/label/c.EndDateGreaterThanExpirationDate';
import 	InvalidDateOrEmptyMilestoneList from '@salesforce/label/c.InvalidDateOrEmptyMilestoneList';
import 	MilestoneEndDateIsLessThanContractStratDate from '@salesforce/label/c.MilestoneEndDateIsLessThanContractStartDate';
import 	confirmGeneratingMilestones from '@salesforce/label/c.confirmGeneratingMilestones';
import 	cannotDeleteSentMilestones from '@salesforce/label/c.cannotDeleteSentMilestones';
import 	confirmReplacingMilestones from '@salesforce/label/c.confirmReplacingMilestones';
import 	confirmDeletingMilestones from '@salesforce/label/c.confirmDeletingMilestones';
import 	milestonesReplacedSuccessfully from '@salesforce/label/c.milestonesReplacedSuccessfully';
import 	milestonesDeletedsuccessfully from '@salesforce/label/c.milestonesDeletedsuccessfully';
import 	MilestoneNotReccurent from '@salesforce/label/c.MilestoneNotReccurent';
import 	FillInCostCenterPurchaseFamilyCodeFields from '@salesforce/label/c.FillInCostCenterPurchaseFamilyCodeFields';

const TOAST_VARIANT_SUCCESS = 'success';
const TOAST_VARIANT_ALERT = 'alert';
const TOAST_VARIANT_ERROR = 'error';
const REPLACE_METHOD = 'Replace';
const GENERATE_METHOD = 'Generate';


export default class Lwc009_GenerateMileStones extends LightningElement {

    @track isDialogVisible = false;

    SelectedItems;
    SelectedItemsId=[];
    @track openmodel = false;
    @track error = '';
    @track DisableGenerateButton = false;
    @track DisableDeleteButton = false;
   // @track EndDate;
    @track contract;
    @track columns;
    @api recordId;
    contractObjectName='ContractLine__c';
    contractFieldSet='FieldSetMilestone';
    purchaseFamilyCodeObjectName='PurchaseFamilyCode__c';
    costCenterObjectName='CostCenter__c';
    budgetObjectName='Budget__c';
    sentStatus='Envoyé';
    @track MileStones;
    @track MileStonesCreatedManually;
    @track Message=confirmGeneratingMilestones;
    @track Method='Generate';
    @track MilestonesToDelete=[];
    @track data;
    @track sortBy;
    @track sortDirection;

    @track  totalPages;
    @track  totalMilestones;
    @track  slicedMilestones;
    @track  currentPage;
    @track page = 1;
    @track from = 1;
    @track to;
    @track perpage = 5;
    @track startIndex ;
    @track endIndex ;
    @track pages = [];
    set_size = 5;
    @track isLoading = false;

    async connectedCallback() {

      console.log('hello reda');
      

        this.GetJsonFieldSet();
        this.fetchRecords();
          getContractById({contractId:this.recordId})
          .then((data) => {
            this.contract = data;

            })
            .catch((error) => {
              if (error) {
                console.log(" getContractById err "+JSON.stringify(error));
              }
            });
            this.totalMilestones = await countAllMilestones({contractIds:this.recordId});
  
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
      this.error='';
        let page = this.page;
        let perpage = this.perpage;
         this.startIndex = (page * perpage) - perpage;
         this.from=this.startIndex+1;

         this.endIndex = (page * perpage)>this.totalMilestones ? this.totalMilestones :page * perpage  ;
         this.to=this.endIndex;
        this.totalPages=this.pages.length;

        return this.MileStonesCreatedManually.slice( this.startIndex,  this.endIndex);
    }
    setPages = (data) => {
        let numberOfPages = Math.ceil(data.length / this.perpage);
        for (let index = 1; index <= numberOfPages; index++) {
            this.pages.push(index);
        }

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
    getMileStoneById({contractId:this.recordId})
    .then(( data) => {
        if (data) {
          this.data = data;
          let index=0;
          for (index = 0; index < data.length; index++) {       
            data[index]['NameToDisplay']=data[index]['Name']!=undefined ? data[index]['Name'] : "";
            data[index]['PurchaseFamilyCode__cToDisplay']=data[index]['PurchaseFamilyCode__r'] !=undefined ? data[index]['PurchaseFamilyCode__r'].Name :"";;
            data[index]['CostCenter__cToDisplay']=data[index]['CostCenter__r'] !=undefined ? data[index]['CostCenter__r'].Name :"";
            data[index]['Budget__cToDisplay']=data[index]['Budget__r'] !=undefined ? data[index]['Budget__r'].Name :"";
            data[index]['Name']='/lightning/r/'+this.contractObjectName+'/' + data[index]['Id'] + '/view';
            data[index]['PurchaseFamilyCode__c']=  data[index]['PurchaseFamilyCode__c'] !=undefined ? '/lightning/r/'+this.purchaseFamilyCodeObjectName+'/' + data[index]['PurchaseFamilyCode__c'] + '/view' : '';
            data[index]['CostCenter__c']=data[index]['CostCenter__c']  !=undefined ? '/lightning/r/'+this.costCenterObjectName+'/' + data[index]['CostCenter__c'] + '/view' :'';
            data[index]['Budget__c']=data[index]['Budget__c']  !=undefined ? '/lightning/r/'+this.budgetObjectName+'/' + data[index]['Budget__c'] + '/view' :'';
           }
  
        this.MileStones= data;

        }else{ 

        }
      })
      .catch((error) => {
        if (error) {
         
          console.log("getMileStoneById "+(error));
        }
      });
  //getManuallyCreatedMileStoneById
  getManuallyCreatedMileStoneById({contractId:this.recordId})
  .then(( data) => {
      if (data) {
        this.data = data;
        let index=0;
        for (index = 0; index < data.length; index++) {       
          data[index]['NameToDisplay']=data[index]['Name']!=undefined ? data[index]['Name'] : "";
          data[index]['PurchaseFamilyCode__cToDisplay']=data[index]['PurchaseFamilyCode__r'] !=undefined ? data[index]['PurchaseFamilyCode__r'].Name :"";;
          data[index]['CostCenter__cToDisplay']=data[index]['CostCenter__r'] !=undefined ? data[index]['CostCenter__r'].Name :"";
          data[index]['Budget__cToDisplay']=data[index]['Budget__r'] !=undefined ? data[index]['Budget__r'].Name :"";
          data[index]['Name']='/lightning/r/'+this.contractObjectName+'/' + data[index]['Id'] + '/view';
          data[index]['PurchaseFamilyCode__c']=  data[index]['PurchaseFamilyCode__c'] !=undefined ? '/lightning/r/'+this.purchaseFamilyCodeObjectName+'/' + data[index]['PurchaseFamilyCode__c'] + '/view' : '';
          data[index]['CostCenter__c']=data[index]['CostCenter__c']  !=undefined ? '/lightning/r/'+this.costCenterObjectName+'/' + data[index]['CostCenter__c'] + '/view' :'';
          data[index]['Budget__c']=data[index]['Budget__c']  !=undefined ? '/lightning/r/'+this.budgetObjectName+'/' + data[index]['Budget__c'] + '/view' :'';
         }

      this.MileStonesCreatedManually= data;
      this.setPages(this.MileStonesCreatedManually);

      }else{ 
        this.closeAuraModal();
        this.showToastHandler('Erreur',NoMilestoneFound,TOAST_VARIANT_ALERT);
      }
    })
    .catch((error) => {
      if (error) {
       
        console.log("getMileStoneById "+(error));
      }
    });
  }
    GetJsonFieldSet(){
        getFieldSet({ sObjectName: this.contractObjectName ,fieldSetName: this.contractFieldSet })
        .then((data) => {
          if (data) {    
            this.columns=(JSON.parse(data));
          }
        })
        .catch((error) => {
          if (error) {           
            console.log("GetFieldSet "+(error));
          }
        });
      }
     /* SelectMileStonesToProcess(event){
        this.SelectedItems = event.detail.selectedRows;
  
        if(this.SelectedItems && this.SelectedItems.length==1 ){         
          this.EnableGenerateButton=false;
  
        }else{
          this.EnableGenerateButton=true;

        }
        if(this.SelectedItems && this.SelectedItems.length>0){
          this.EnableDeleteButton=false;
        }else{
          this.EnableDeleteButton=true;

        }
       }*/

       Generate(event){        
         this.error='';
         this.validate();
      }
       
      Delete(event){
        if(this.SelectedItems && this.SelectedItems.length>0){
          let  MilestoneWithSentStatus = this.SelectedItems.filter(e => 
            e.Status__c  ===this.sentStatus
          );
          if(MilestoneWithSentStatus && MilestoneWithSentStatus.length>0){
            this.error=cannotDeleteSentMilestones;
          }else{
            this.error='';
            this.Method='Delete';
            this.MilestonesToDelete=this.SelectedItems;
            this.Message=confirmDeletingMilestones;
            this.isDialogVisible=true;
          }

        }
      }

  /*  changingEndDate(event) { 

        this.EndDate= event.detail.value;  
        if(this.SelectedItems && this.SelectedItems.length==1 ){         
          this.EnableGenerateButton=false;
        }else{
          this.EnableGenerateButton=true;
        } 
                            }*/
    //Toast Handler
    showToastHandler(title,message,variant){
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
                mode: 'sticky'

            }),
        );
    }
    // Closes aura modal blank
    closeAuraModal(){
        var value = true; 
                 const valueChangeEvent = new CustomEvent("closeQuickActionModal", {
                        detail: { value }
                 });
        this.dispatchEvent(valueChangeEvent); 
    }

     handleClick(event){
      if(event.target.name === 'confirmModal'){
          if(event.detail !== 1){

              if(event.detail.status === 'confirm') {
                if(this.Method===GENERATE_METHOD){
                  // get min between contract expiration date and 31/12/ currrent year
                  // 11 is the month and it's considered Decembre, since January is 0
                 let minDate = this.MinBetweenTwoDate([this.contract.ExpirationDate__c, new Date(new Date().getFullYear(), 11, 31 )]);
                 this.isLoading = true ; 
                  generateMileStones({ milestones: this.MileStonesCreatedManually , EndDate: minDate })
                  .then((data) => {
                    if (data!=null) {
                     // this.publishMC();
                     this.isLoading = false ; 

                     this.closeAuraModal();
                    this.showToastHandler('Succés',MilestoneGeneratedSuccessfully,TOAST_VARIANT_SUCCESS);
                      setTimeout(function(){ 
                        window.location.reload();
                      }, 3000);                   

                    }
                    else{
                   
                      this.showToastHandler('Erreur',MilestoneGeneratedUnsuccessfully,TOAST_VARIANT_ERROR);
                      this.closeAuraModal();
                    }
                  })
                  .catch((error) => {
                    if (error) {
                      console.log(" generateMileStones err "+JSON.stringify(error));
                      this.showToastHandler('Erreur',  error.body.pageErrors[0].message  ,TOAST_VARIANT_ERROR);

                    }
                  });
                }else if(this.Method=== REPLACE_METHOD ){
                  let minDate = this.MinBetweenTwoDate([this.contract.ExpirationDate__c, new Date(new Date().getFullYear(), 11, 31 )]);
                  this.isLoading = true ; 
                  replaceMilestones({milestones : this.MileStonesCreatedManually , EndDate:minDate })
                  .then((data) => {
                    if (data!=null) {
                      this.isLoading = false ; 

                      this.closeAuraModal();
                        this.showToastHandler('Succés',milestonesReplacedSuccessfully,TOAST_VARIANT_SUCCESS);
                      console.log('replaceMilestones before calling ');
                      setTimeout(function(){ 
                        window.location.reload();
                      }, 3000); 

                    }
                    else{
                      this.showToastHandler('Erreur',MilestoneGeneratedUnsuccessfully,TOAST_VARIANT_ERROR);
                      this.closeAuraModal();
                    }
                  })
                  .catch((error) => {
                    if (error) {
                      console.log(" generateMileStones err "+JSON.stringify(error));
                      this.showToastHandler('Erreur',error.body.pageErrors[0].message,TOAST_VARIANT_ERROR);

                    }
                  });

                }
                

              }else if(event.detail.status === 'cancel'){

              }
          }

          //hides the component
          this.isDialogVisible = false;
      }
  }
  validate(){

      getContractById({contractId:this.recordId})
      .then((data) => {

       /*  if(!this.SelectedItems ){     
        this.error=InvalidDateOrEmptyMilestoneList;    
        this.isDialogVisible=false;   
        this.EnableGenerateButton=true;  
      }
     else if(data.ContractStartDate__c>this.EndDate){
            this.error=MilestoneEndDateIsLessThanContractStratDate;
            this.isDialogVisible=false;  
          } 
          else if (data.ExpirationDate__c<this.EndDate) {
            this.error=EndDateGreaterThanExpirationDate;
            this.isDialogVisible=false;
          } 
         else if (data.CostCenter__c == '' || data.PurchaseFamilyCode__c == '') {
            this.error=FillInCostCenterPurchaseFamilyCodeFields;
            this.isDialogVisible=false;
          }*/
       // else{
            let isRecurrent=true;
            let fielsdMissing=false;
                for(let i=0;i<this.MileStonesCreatedManually.length ;i++){
                  if(this.MileStonesCreatedManually[i].Recurrent__c==false){
                    isRecurrent=false;
                    break;
                  }
                   if(this.MileStonesCreatedManually[i].CostCenter__c=='' || this.MileStonesCreatedManually[i].PurchaseFamilyCode__c=='' ){
                    fielsdMissing=true;
                    break;
                  }
  
                }
                if(fielsdMissing){
                  this.error=FillInCostCenterPurchaseFamilyCodeFields;
                  this.isDialogVisible=false;
                }
                if(!isRecurrent){
                  this.error=MilestoneNotReccurent;
                  this.isDialogVisible=false;
                }else{
                  if(this.error===''){
                      let index=0;
                      for( index=0; index<this.MileStonesCreatedManually.length;index++){
                        this.MilestonesToDelete = this.MileStones.filter(e => 
                          e.CompleteDescription__c === this.MileStonesCreatedManually[index].CompleteDescription__c&&
                          e.Contract__c === this.MileStonesCreatedManually[index].Contract__c &&
                          e.Status__c!==this.sentStatus  &&
                          e.PurchaseFamilyCode__c === this.MileStonesCreatedManually[index].PurchaseFamilyCode__c &&
                          e.CostCenter__c === this.MileStonesCreatedManually[index].CostCenter__c &&
                          e.HTAmount__c === this.MileStonesCreatedManually[index].HTAmount__c &&
                          e.TVACode__c === this.MileStonesCreatedManually[index].TVACode__c   &&
                          e.Budget__c === this.MileStonesCreatedManually[index].Budget__c 

                        );
                        console.log('MilestonesToDelete '+this.MilestonesToDelete);
                        if( this.MilestonesToDelete && this.MilestonesToDelete.length>1){
                          this.Message=confirmReplacingMilestones;
                        this.Method = REPLACE_METHOD;
                        }else{
                          this.Message=confirmGeneratingMilestones;
                          this.Method = GENERATE_METHOD;
                        }
  
                      }                    
                    this.isDialogVisible=true;
                    console.log('  err '+this.error);                   
                 }
                }
          //}
        })
        .catch((error) => {
          if (error) {
            console.log(" validate err "+(error.message));
          }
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
   // let parseData = JSON.parse(JSON.stringify(this.MileStones.slice( this.startIndex,  this.endIndex)));
    let parseData = JSON.parse(JSON.stringify(this.MileStonesCreatedManually));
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
    this.MileStonesCreatedManually = parseData;


}
// source https://www.w3resource.com/javascript-exercises/javascript-date-exercise-12.php
  MinBetweenTwoDate(all_dates) {
    var min_dt = all_dates[0],
    min_dtObj = new Date(all_dates[0]);
    all_dates.forEach(function(dt, index)
      {
      if ( new Date( dt ) < min_dtObj)
        {
        min_dt = dt;
        min_dtObj = new Date(dt);
        }
      });
    return min_dt;
    }
    
}