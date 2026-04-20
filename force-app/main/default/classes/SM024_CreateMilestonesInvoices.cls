/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description controller that is called in CreateInvoicesBeforeMilestonesDateBatch
 * in order to  Create Invoices two days before MilestonesDate
 */
public with sharing class SM024_CreateMilestonesInvoices {
    
    public static void CreateInvoices(List<ContractLine__c> milestones){
        Map<Id,Invoice__c> InvoiceWithContractIdMap= new Map<Id,Invoice__c>();
        Map<Id,Contract__c> contractWithIdsMap= new Map<Id,Contract__c>();
        List<Invoice__c> factures= new List<Invoice__c>();
        Set<Id> invoiceIds= new Set<Id>();
        Set<Id> contractIds = new Set<Id>();
        List<ContractLine__c> clNotProcessed =  new List<ContractLine__c> ();
        List<ContractLine__c> clToProcess =  new List<ContractLine__c> ();
        List<InvoiceLine__c> lignesDefactures = new List<InvoiceLine__c>();
        List<WR002_GetSfdcError> lstSfdcList = new List<WR002_GetSfdcError>(); 

        Id ContractBaseInvoiceRecordTypeId = ObjectUtils.recordTypeIdByDevName( EM012_Invoice.SOBJECT_API_NAME ,EM008_Contract.CONTRAT_BASE_INVOICE_RECORD_TYPE_DEV_NAME);
        for( ContractLine__c cl:milestones){
            contractIds.add(cl.Contract__c);
        }
        // get contract map with Id by Id in order to set PaymentMethod__c , PayementConditions__c
        contractWithIdsMap = EM008_Contract.getMapContractById(contractIds);
        for( ContractLine__c cl:milestones){
            if(cl.TECH_IsGeneratedForRAS__c != true){
            
        
                if(contractWithIdsMap.get(cl.Contract__c) != null && contractWithIdsMap.get(cl.Contract__c).PaymentMethod__c != null 
                && contractWithIdsMap.get(cl.Contract__c).PaymentConditions__c != null  ){
                //On crée des factures que pour les contrats approuvé 
                    if(contractWithIdsMap.get(cl.Contract__c).Status__c == EM008_Contract.APPROAVAL_STATUS_APPROVED){
                        // set milestones status = Envoyé 
                        cl.Status__c = EM009_ContractLine.STATUS_ENVOYE;
                        Invoice__c facture= new Invoice__c(RecordTypeId = ContractBaseInvoiceRecordTypeId , 
                                                        Entity__c=cl.Entity__c ,
                                                        Contract__c =cl.Contract__c , 
                                                        Status__c =EM012_Invoice.STATUS_EN_COURS_CREATION ,  
                                                        Supplier__c = cl.Contract__r.NomFournisseur__c ,  
                                                        InvoiceDate__c = cl.MilestoneDate__c , 
                                                        PaymentMethod__c = contractWithIdsMap.get(cl.Contract__c).PaymentMethod__c  ,
                                                        PaymentCondition__c  =  contractWithIdsMap.get(cl.Contract__c).PaymentConditions__c,
                                                        PostingDate__c =   date.today() ,
                                                        CurrencyIsoCode  = contractWithIdsMap.get(cl.Contract__c).CurrencyIsoCode ); 
                        
                                                        

                        InvoiceWithContractIdMap.put(cl.Id,facture);   
                        clToProcess.add(cl); 
                    }
    
            
                }else{
                    cl.TECH_MilestoneHasError__c = true ;
                    clNotProcessed.add(cl);
                }
            }
        }
        Map < Id , ContractLine__c > rasLineWithContractlineIdMap = new Map < Id , ContractLine__c >();
        // get Map with contratLine Id with Ras CL 
        for( ContractLine__c cl : clToProcess ){
            for(ContractLine__c milestone :  milestones ){
                if(cl.MilestoneDate__c == milestone.MilestoneDate__c &&  milestone.TECH_IsGeneratedForRAS__c == true &&  cl.Contract__c == milestone.Contract__c ){
                    rasLineWithContractlineIdMap.put(cl.Id , milestone);
                }
            }
        }

        if(InvoiceWithContractIdMap.size() > 0){
            System.debug(' InvoiceWithContractIdMap.values() '+InvoiceWithContractIdMap.values());

            insert InvoiceWithContractIdMap.values();
        }

        


        for( ContractLine__c cl : clToProcess){
            Invoice__c inv = InvoiceWithContractIdMap.get(cl.Id);
            System.debug('invoice Id'+inv.Id);
            System.debug('cl'+cl);
            string dateStr = DateTime.newInstance(cl.MilestoneDate__c.year(),cl.MilestoneDate__c.month(),cl.MilestoneDate__c.day()).format('dd-MM-yyyy');
            if(inv != null){
                System.debug('cl.TTCAmountInvoiced__c'+cl.TTCAmountInvoiced__c);
                InvoiceLine__c ligneDeFacture= new InvoiceLine__c(CostCenter__c= cl.CostCenter__c , 
                                                                  PurchaseFamilyCode__c= cl.PurchaseFamilyCode__c ,
                                                                  TVACode__c = cl.TVACode__c ,  
                                                                  Invoice__c = inv.Id , 
                                                                  Entity__c = cl.Entity__c ,
                                                                  ContractLine__c= cl.Id , 
                                                                  TTCAmountInvoiced__c = cl.TTCAmountInvoiced__c , 
                                                                  VATAmount__c = cl.TVAAmount__c ,
                                                                  ProductName__c= cl.CompleteDescription__c,
                                                                  UnitPriceHT__c = cl.HTAmount__c	, 
                                                                  Quantity__c = 1 , 
                                                                  FullDescription__c = cl.CompleteDescription__c + ' - '+dateStr,
                                                                  CurrencyIsoCode  = contractWithIdsMap.get(cl.Contract__c).CurrencyIsoCode
                                                                  );
                lignesDefactures.add(ligneDefacture);
                System.debug(' 00000000 rasLineWithContractlineIdMap '+rasLineWithContractlineIdMap.size());
                if(rasLineWithContractlineIdMap.containsKey(cl.Id) && rasLineWithContractlineIdMap.get(cl.Id) != null &&  
                                rasLineWithContractlineIdMap.get(cl.Id).Contract__c == cl.Contract__c){
                        ContractLine__c rasCL = rasLineWithContractlineIdMap.get(cl.Id);
                        System.debug(' 00000000 rasCL '+rasCL);
                           InvoiceLine__c ligneDeRas= new InvoiceLine__c(CostCenter__c = rasCL.CostCenter__c , 
                                                                  PurchaseFamilyCode__c = rasCL.PurchaseFamilyCode__c ,
                                                                  TVACode__c = rasCL.TVACode__c ,  
                                                                  Invoice__c = inv.Id , 
                                                                  Entity__c = rasCL.Entity__c ,
                                                                  ContractLine__c = rasCL.Id , 
                                                                  TTCAmountInvoiced__c = rasCL.TTCAmountInvoiced__c , 
                                                                  VATAmount__c = rasCL.TVAAmount__c ,
                                                                  ProductName__c= rasCL.CompleteDescription__c,
                                                                  UnitPriceHT__c = rasCL.HTAmount__c	, 
                                                                  Quantity__c = 1 , 
                                                                  FullDescription__c = rasCL.CompleteDescription__c + ' - '+dateStr,
                                                                  CurrencyIsoCode  = contractWithIdsMap.get(cl.Contract__c).CurrencyIsoCode
                                                                  );
               lignesDefactures.add(ligneDeRas);
               System.debug('ligneDeRas' + ligneDeRas);
                rasLineWithContractlineIdMap.get(cl.Id).Status__c = EM009_ContractLine.STATUS_ENVOYE;
                System.debug(' 00000000 statut ' +rasLineWithContractlineIdMap.get(cl.Id).Status__c);
                System.debug(' 00000000 lignesDefactures.size() ' +lignesDefactures.size());


                }
                
                invoiceIds.add(inv.Id);
            }
        }
        if(lignesDefactures.size() > 0){
            System.debug( ' ligne de facture '+lignesDefactures);
            insert lignesDefactures;
        }
        // update milestone status to Envoyé
        ObjectUtils.updateByPassingValidation(clToProcess);
		ObjectUtils.updateByPassingValidation(rasLineWithContractlineIdMap.values());


        if(invoiceIds.size() > 0){
            // get new invoices in order to update status and SupplierInvoiceNumber__c 
            factures = EM012_Invoice.getListByIds(invoiceIds);

            // Modification du Status des factures de "En cours de création" à "Validée" Apres que le Workflow
            //"PR004_Gestion des lignes  facture" finit sle traitement sur les factures
            for(Invoice__c invoice :factures){
                invoice.SupplierInvoiceNumber__c = invoice.Name;
                invoice.Status__c = EM012_Invoice.STATUS_VALIDEE;
            }
            PAD.bypassUpdatePermission = true ;
            Database.SaveResult[] result = Database.update(factures ,false);

            
            for(Integer i=0; i < result.size(); i++) {

                if(!result.get(i).isSuccess()) {
                    Database.Error errors =  result.get(i).getErrors().get(0);
                    WR002_GetSfdcError err = new WR002_GetSfdcError();
                    err.recordId = factures.get(i).Id;
                    err.action='Create Invoices for Milestones (Batch)';
                    err.className = 'SM024_CreateMilestonesInvoices';
                    err.msgError = ' Une erreur s\'est produite: '+ errors.getMessage();
                    lstSfdcList.add(err);
                }
            }
            PAD.bypassUpdatePermission = false ;

            }

            if(clNotProcessed.size() > 0){
                ObjectUtils.updateByPassingValidation(clNotProcessed);
                for(ContractLine__c cl : clNotProcessed ){
                     WR002_GetSfdcError err = new WR002_GetSfdcError();
                      err.recordId = cl.Contract__c ;
                      err.action='Create Invoices for Milestones (Batch)';
                      err.className = 'SM024_CreateMilestonesInvoices ';
                      err.msgError = ' Une erreur s\'est produite : Il faut remplir les champs : "Méthode de paiment" ,'+
                      ' "Condition de paiement" au niveau du contrat '+cl.Contract__c;
                      lstSfdcList.add(err);
                }
            }
        if(lstSfdcList.size() >0 ){
            SM011_ManageError.createErrorRecord(lstSfdcList);
        }
            
    }
}