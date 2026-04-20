/**
 * @author ANISS MBARKI
 * @date Création 16/09/2020
 * @description
 * @Historique : 
 *  #CH01 : 01/02/2023 -- Evolution PLF 2023 
 *  #CH02 : 13/05/2024 -- Evolution LF 2024 TVA
 *  #Last Modification: YAHYA JAMALDINE, REDA MIHERADI.
 */
@RestResource(urlMapping='/invoicesnew/*')
global with sharing class GetInvoiceU3Rest_new {

    private final static Integer DEFAULT_DECIMAL_PLACES = 2;
    private final static String RT_PassengerSupplier = EM001_Account.RT_PassengerSupplier;
    private final static String RT_AvoirInvoice = EM012_Invoice.RT_Avoir;
    private final static String RT_Avance = EM012_Invoice.RT_Avance;
    private final static String RT_ContractBaseInvoice = EM012_Invoice.RT_ContractBaseInvoice;
    private final static String RT_BasicInvoiceOrderForm = EM012_Invoice.RT_BasicInvoiceOrderForm;
    private final static Map<String,String> mapFixedValues = EM040_InterfaceParameterMdt.getMapByInterfaceName(new Set<String>{'U3'});
    //#CH03: Start
    private final static Map<String,Interface_U3_RAS__mdt> mapRASFixedValues = EM044_InterfaceU3RASmdt.getMapByInterfaceName(new Set<String>{'U3'});
    private final static List<String> PAYS_CIMA = new List<String>{'CI', 'CM', 'GA','SN'};
    //#CH03: End

    //#CH01 : Start
    private final static Decimal AUTO_ENTREPRENEUR_MONTANT_CA = Decimal.valueOf(System.Label.AutoEntrepreneurMontantCA);
    //#CH01 : End

    @HttpPost
    global static WR005_ResponseU3Wrapper getFiltredInvoices() {
        System.debug('***************************************============ getFiltredInvoices ============***************************************');
        WR004_RequestU3Wrapper requestRecord = (WR004_RequestU3Wrapper) JSON.deserialize(RestContext.request.requestBody.toString(), WR004_RequestU3Wrapper.class);
        List<SObject> recordsToUpdate = new List<SObject>();
        List<SObject> recordsToBeTagged = new List<SObject>();

        List<WR005_ResponseU3Wrapper.Error> errors = GetInvoiceU3Rest_newUtility.checkRequest(requestRecord);
        if(errors.size() > 0){
            return new WR005_ResponseU3Wrapper(errors);
        }

        WR005_ResponseU3Wrapper resp = new WR005_ResponseU3Wrapper();

        //Set FH Fixed Values
        resp.FH.feederCode = mapFixedValues.get('feederCode');//SF
        resp.FH.feederCountryCode = mapFixedValues.get('feederCountryCode');//MA
        resp.FH.copernicInterfaceNumber = mapFixedValues.get('copernicInterfaceNumber');//MA3
        
        Integer countOfTotalRecords = 1 ;
        Decimal totalAmountOfLines = 0 ;
        Decimal totalAmountForCreditSign = 0 ;
        Decimal totalAmountForDebitSign = 0 ;
        List<WR005_ResponseU3Wrapper.DH_Wrapper> listDH = new List<WR005_ResponseU3Wrapper.DH_Wrapper>();

        System.debug('***************************************============ Debut ListPaiementTechniques ============***************************************');
        List<TechnicalPayment__c> lstTechPaimts = EM037_TechnicalPayment.getListByFilters(GetInvoiceU3Rest_newUtility.getSoqlFilter(requestRecord,''));
        for(TechnicalPayment__c techPaimt : lstTechPaimts){
            if( ( techPaimt.Supplier__r.RecordTypeId == RT_PassengerSupplier && techPaimt.Supplier__r.BlockSendToSAP__c == false ) || ( techPaimt.Supplier__r.TECH_SendedToSap__c == true && techPaimt.Supplier__r.BlockSendToSAP__c == false && techPaimt.Supplier__r.TECH_SapSentDateSupplier__c != null && techPaimt.Supplier__r.TECH_SapSentDateSupplier__c != Date.Today() ) ){
                // 1-- remplir DH
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(techPaimt);
                
                // 2-- remplir DLs K1/K2 Line and S Line
                List<WR005_ResponseU3Wrapper.DL_Wrapper> newDLsList = GetInvoiceU3Rest_newUtility.getMappingDLsCaseOfPaiementTech(techPaimt);//cette liste contient deux element (une ligne K1 ou k2) et (une ligne S)
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = newDLsList.get(0);
                //add header Line To Calcul
                totalAmountOfLines += math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount));
                if(Decimal.valueOf(newDLHeader.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }
                countOfTotalRecords++;
    
                //add ligne S Calcul
                WR005_ResponseU3Wrapper.DL_Wrapper newDLLineS = newDLsList.get(1);
                totalAmountOfLines += math.abs(Decimal.valueOf(newDLLineS.transactionCurrencyAmount));
                if(Decimal.valueOf(newDLLineS.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDLLineS.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDLLineS.transactionCurrencyAmount);
                }
                countOfTotalRecords++;
    
                newDH.DL=newDLsList;
                listDH.add(newDH);
                recordsToUpdate.add(techPaimt);
            }else{
                //on va tagger cette facture pour l'envoyer la prochaine fois
                recordsToBeTagged.add(techPaimt);
            }
        }
        System.debug('***************************************============ Fin ListPaiementTechniques ============***************************************');

        System.debug('***************************************============ Debut ListInvoices ============***************************************');
        Map<Invoice__c,List<InvoiceLine__c>> mapRGLinesPerInvoice = new Map<Invoice__c,List<InvoiceLine__c>>();
        Map<Invoice__c,List<InvoiceLine__c>> mapRASLinesPerInvoice = new Map<Invoice__c,List<InvoiceLine__c>>();
        Map<Invoice__c,WR005_ResponseU3Wrapper.DH_Wrapper> mapDHAvancePerInvoice = new Map<Invoice__c,WR005_ResponseU3Wrapper.DH_Wrapper>();
        List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters(GetInvoiceU3Rest_newUtility.getSoqlFilter(requestRecord,'Invoice__c'));

        //#CH01 : Start
        Map<Invoice__c,List<InvoiceLine__c>> mapPhysiqueRASLinesPerInvoice = new Map<Invoice__c,List<InvoiceLine__c>>();
        Map<Invoice__c,List<InvoiceLine__c>> mapAutoEntrepreneurRASLinesPerInvoice = new Map<Invoice__c,List<InvoiceLine__c>>();
        //#CH01 : End

        //CH02 : Start
        //Map lignes de facture avec Nature de pre: Bien & Travaux Ou Prestation de service
        Map<Invoice__c,List<InvoiceLine__c>> mapFournisseurBT_PSRASLinesPerInvoice = new Map<Invoice__c,List<InvoiceLine__c>>();
        //CH02: End

        //Changement Yahya Jamaldine
        //CH03:Start
        //Map lignes d'une facture caisse
        Map<Invoice__c,List<InvoiceLine__c>> mapCimaCaisseLinesPerInvoice = new Map<Invoice__c,List<InvoiceLine__c>>();
        //Map des facture impacte par la RAS CIMA
        Map<Invoice__c,List<InvoiceLine__c>> mapCimaRASPerInvoice = new Map<Invoice__c,List<InvoiceLine__c>>();
        //CH03:END



        
        Set<Id> accIds = new Set<Id>();
        for(Invoice__c inv : lstInvoices){
            if(inv.Supplier__c != null){
                accIds.add(inv.Supplier__c);
            }
        }


        Map<Id,List<SupplierEntity__c>> mapListSuppEntBySuppId = EM038_SupplierEntity.getMapListSuppEntByAccIds(accIds);

        for(Invoice__c inv : lstInvoices){
              //added (OR IsFournisseurCaisse__c ==True) TO make Caisse Suppliers in consideration since they don't get sended to SAP
              if( ( inv.Supplier__r.RecordTypeId == RT_PassengerSupplier && inv.Supplier__r.BlockSendToSAP__c == false ) || ( inv.Supplier__r.TECH_SendedToSap__c == true && inv.Supplier__r.BlockSendToSAP__c == false && inv.Supplier__r.TECH_SapSentDateSupplier__c != null && inv.Supplier__r.TECH_SapSentDateSupplier__c != Date.Today() ) || ( inv.Supplier__r.IsFournisseurCaisse__c == true && inv.Supplier__r.BlockSendToSAP__c == false  )){
                //#CH01 :Start
                Integer yearInvoice ;
                if(inv.InvoiceDate__c != null){
                    yearInvoice = inv.InvoiceDate__c.year();
                }
                //#CH01 :Start

                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDL = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
    
                // 1-- remplir DH
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv);
                Integer itemNum = 1; 
    
                // 2-- remplir DL header (K1 Ou K2) : ...
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(itemNum,inv);

                if( (inv.RecordTypeId == RT_ContractBaseInvoice && inv.Contract__c != null && ( (inv.Contract__r.RemainingAdvanceAmountToBeDeducted__c > 0 ) || (inv.AvanceTotalAmount__c != null && inv.AvanceTotalAmount__c > 0)) )
                    || (inv.RecordTypeId == RT_BasicInvoiceOrderForm && inv.OrderForm__c != null && inv.OrderForm__r.AdvanceAuthorizedInvoiced__c != null && inv.OrderForm__r.AdvanceAuthorizedInvoiced__c > 0 )
                ){
                    //change methode de paiement =='a ne pas payer' dans le cas d'une facture base Contrat && ["Montant restant de l'avance à déduire" > 0] 
                    newDLHeader.paymentMethod = 'H';//'H':a ne pas payer//toCheck?
                    newDLHeader.partnerBank = null;
                }
                
                String descText;
                countOfTotalRecords++;
                itemNum++;
                listDL.add(newDLHeader);
    
                // 3-- remplir DLs (lignes de factures)
                for(InvoiceLine__c invLine : inv.InvoiceLines__r){
                    Decimal htAmount = 0;
                    Decimal tvaAmount = 0;
                    if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                        htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                        htAmount = GetInvoiceU3Rest_newUtility.setFloorScale(htAmount);
                        if(invLine.TVACode__c != null){
                            tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                            tvaAmount = GetInvoiceU3Rest_newUtility.setFloorScale(tvaAmount);
                        }
                    }
                    Decimal montantTTC = ( htAmount + tvaAmount ) ;  
                    if(montantTTC > 0){
                        System.debug('montantTTC > 0');
                        //le cas d'avance 
                        if(inv.RecordTypeId == RT_Avance){
                                //le cas de tva autoliquide
                                if(invLine.TVACode__r.AutoLiquidation__c == true && tvaAmount > 0){
                                    //reduire le montantTVA From le ttc de headerLIne(K1OrK2)
                                    Decimal ttcHeader = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                                    ttcHeader -= tvaAmount;
                                    listDL.get(0).transactionCurrencyAmount = '-' + String.valueOf(ttcHeader) ;
                                }
    
                                //remplir ligne de type S
                                WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLs(itemNum,inv,invLine);
        
                                listDL.add(newDL);
                                countOfTotalRecords++;
                                itemNum++;
                                totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                                if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                                    totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                                }else{
                                    totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                                }
            
                                //remplir descText
                                if(descText == null){
                                    descText = invLine.FullDescription__c;
                                }
                        }
                        //tester si une ligne de type retenu de garantie !
                        else if(invLine.Type__c != null && invLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_RG ){
                            //if(montantTTC > 0){//invLine.PurchaseFamilyCode__c != null && 
                                //remplir la map :
                                if(mapRGLinesPerInvoice.get(inv) != null){
                                    mapRGLinesPerInvoice.get(inv).add(invLine);
                                }else{
                                    mapRGLinesPerInvoice.put(inv,new List<InvoiceLine__c>{invLine});
                                }
        
                                //change le DLHeader ttc :
                                Decimal ttcAmmount = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                                ttcAmmount -= montantTTC;
                                //le cas d'avoir le ttc positif
                                if( inv.RecordTypeId == RT_AvoirInvoice ){
                                    listDL.get(0).transactionCurrencyAmount = String.valueOf(ttcAmmount) ;
                                }else{//les autres factures et paiemntTech negatif
                                    listDL.get(0).transactionCurrencyAmount = '-' + String.valueOf(ttcAmmount) ;//ttc??
                                }
                            //}
                        }//tester si la ligne est de type avance Si OUi on ignore cette ligne (gerer dans un autre interface!)
                        /* else if(invLine.Type__c != null && invLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_AVANCE ){
                            //change le DLHeader ttc :
                            Decimal ttcAmmount = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                            ttcAmmount -= montantTTC;
                            //le cas d'avoir le ttc positif
                            if( inv.RecordTypeId == RT_AvoirInvoice ){
                                listDL.get(0).transactionCurrencyAmount = String.valueOf(ttcAmmount) ;
                            }else{//les autres factures
                                listDL.get(0).transactionCurrencyAmount = '-' + String.valueOf(ttcAmmount) ;
                            }
                        } */
                        //tester si une ligne de facture liée a une ligne contrat de type RAS
                        /* else if(invLine.ContractLine__c != null && invLine.ContractLine__r.TECH_IsGeneratedForRAS__c == true){
                            //if(montantTTC > 0){//invLine.PurchaseFamilyCode__c != null &&
                                //remplir la map :
                                if(mapRASLinesPerInvoice.get(inv) != null){
                                    mapRASLinesPerInvoice.get(inv).add(invLine);
                                }else{
                                    mapRASLinesPerInvoice.put(inv,new List<InvoiceLine__c>{invLine});
                                }
        
                                //change le DLHeader ttc :
                                Decimal ttcAmmount = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                                ttcAmmount -= montantTTC;
                                //le cas d'avoir le ttc positif
                                if( inv.RecordTypeId == RT_AvoirInvoice ){
                                    listDL.get(0).transactionCurrencyAmount = String.valueOf(ttcAmmount) ;
                                }else{//les autres factures et paiemntTech negatif
                                    listDL.get(0).transactionCurrencyAmount = '-' + String.valueOf(ttcAmmount) ;//ttc??
                                }
                            //}
                        } */
                        else{
                            //le cas de tva autoliquide
                            if(invLine.TVACode__r.AutoLiquidation__c == true && tvaAmount > 0){
                                //reduire le montantTVA From le ttc de headerLIne(K1OrK2)
                                Decimal ttcHeader = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                                ttcHeader -= tvaAmount;
        
                                //le cas d'avoir le ttc positif
                                if( inv.RecordTypeId == RT_AvoirInvoice ){
                                    listDL.get(0).transactionCurrencyAmount = String.valueOf(ttcHeader) ;
                                }else{//les autres factures et paiemntTech negatif
                                    listDL.get(0).transactionCurrencyAmount = '-' + String.valueOf(ttcHeader) ;
                                }
                            }
        
                            //4-- remplir ligne de type A ou S
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLs(itemNum,inv,invLine);
    
                            listDL.add(newDL);
                            countOfTotalRecords++;
                            itemNum++;
                            totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                            if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                                totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                            }else{
                                totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                            }
        
                            //remplir descText
                            if(descText == null){
                                descText = invLine.FullDescription__c;
                            }
            
                            //add this after le changement de creation d'une facture pour la RAS et une facture pour le loyer
                            if(invLine.ContractLine__c != null && invLine.ContractLine__r.TECH_IsGeneratedForRAS__c == true){
                                //remplir default vendorId for RAS
                                if(inv.Country__c != null){
                                    String countryCode = inv.Country__c;
                                    listDL.get(0).vendorNo = mapFixedValues.get('defaultVendorIdForRAS_'+countryCode);
                                }
                                //change methode de paiement =='a ne pas payer'
                                listDL.get(0).paymentMethod = 'H';
                                listDL.get(0).partnerBank = null;
                                listDL.get(0).itemText = invLine.FullDescription__c;
                            }    
                        }

                        //#CH01 : Start
                        //** le cas de fournisseur physique Assujettie à la RAS */
                        if( yearInvoice >= 2023 && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c == 'Physique' && (inv.Supplier__r.RegimeFiscal__c == 'RNS' || inv.Supplier__r.RegimeFiscal__c == 'RNR') ){
                            if(invLine.PurchaseFamilyCode__r.AssujettieRAS__c == true ){
                                //remplir la map :
                                if(mapPhysiqueRASLinesPerInvoice.get(inv) != null){
                                    mapPhysiqueRASLinesPerInvoice.get(inv).add(invLine);
                                }else{
                                    mapPhysiqueRASLinesPerInvoice.put(inv,new List<InvoiceLine__c>{invLine});
                                }
                            }
                          
                        //** le cas de fournisseur Auto-entrepreneur Assujettie à la RAS */
                        }
                        else if( yearInvoice >= 2023 && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c == 'Auto-entrepreneur' &&
                                    inv.Tech_CurrentCAInStatusValide__c > AUTO_ENTREPRENEUR_MONTANT_CA
                                ){
                                    //remplir la map :
                                    if(mapAutoEntrepreneurRASLinesPerInvoice.get(inv) != null){
                                        mapAutoEntrepreneurRASLinesPerInvoice.get(inv).add(invLine);
                                    }else{
                                        mapAutoEntrepreneurRASLinesPerInvoice.put(inv,new List<InvoiceLine__c>{invLine});
                                    }
                        }
                        //#CH01 : End
 
                        //#CH02: Start
                        //** Le cas de prestataire de service ( Personnes physique) || (Bien et Travaux)
                        if(inv.InvoiceDate__c  > Date.newInstance(2024, 7 , 1) && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c =='Physique'  && (invLine.NatureDePrestation__c == 'Bien & travaux' || invLine.NatureDePrestation__c == 'Prestation de service')){
                            System.debug('i will add this line to the mapFournisseurBT_PSRASLinesPerInvoice');
                            //remplir la map  mapFournisseurBT_PSRASLinesPerInvoice:
                            if(mapFournisseurBT_PSRASLinesPerInvoice.get(inv) != null){
                                mapFournisseurBT_PSRASLinesPerInvoice.get(inv).add(invLine);
                            }else{
                                mapFournisseurBT_PSRASLinesPerInvoice.put(inv,new List<InvoiceLine__c>{invLine});
                            }
                        }
                        //#CH02: End

                        //Le cas d'avoir des Factures caisse CIMA
                        //CH03: Start
                        if(inv.RecordTypeId==EM012_Invoice.RT_Caisse && inv.Supplier__r.isFournisseurCaisse__c==true && PAYS_CIMA.contains(inv.Supplier__r.Country__c)){
                            System.debug('Inside map of Facture Caisse Lines');
                            //remplir la map   mapCimaCaisseLinesPerInvoice:
                            if( mapCimaCaisseLinesPerInvoice.get(inv) != null){
                                mapCimaCaisseLinesPerInvoice.get(inv).add(invLine);
                            }else{
                                mapCimaCaisseLinesPerInvoice.put(inv,new List<InvoiceLine__c>{invLine});
                            }
                        }
                        //CH03
                        //**le cas de fournisseur cima Assujettie à la RAS */
                        if(PAYS_CIMA.contains(inv.Supplier__r.Country__c) && inv.Supplier__r.WHTCode__c!=null){
                            System.debug('Inside map of Facture CIMA Assujettie à la RAS ');
                            //remplir la map   mapCimaRASPerInvoice:
                            if( mapCimaRASPerInvoice.get(inv) != null){
                                mapCimaRASPerInvoice.get(inv).add(invLine);
                            }else{
                                mapCimaRASPerInvoice.put(inv,new List<InvoiceLine__c>{invLine});
                            }
                        }

                        //CH03
                    }
                }

                // 4-- remplir DL de type WT
                if(inv.RecordTypeId != RT_Avance && inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null ){
                    for( SupplierEntity__c suppEnt : mapListSuppEntBySuppId.get(inv.Supplier__c) ){
                        if( inv.Entity__c != null && inv.Entity__c == suppEnt.Entity__c ){
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = GetInvoiceU3Rest_newUtility.getMappingDLCaseOfWT(itemNum,listDL,suppEnt); 
                            listDL.add(newDL_WT);
                            countOfTotalRecords++;
                            itemNum++;
                            break;
                        }
                    }
                }
    
                //remplir itemText en se basant
                if( inv.RecordTypeId == RT_Avance && (inv.Contract__c != null || inv.OrderForm__c != null) ){
                    if(inv.Contract__c != null){
                        listDL.get(0).itemText = 'Avance pour le contrat ('+inv.Contract__r.Name+' )';
                    }else{
                        listDL.get(0).itemText = 'Avance pour le bon de commande ('+inv.OrderForm__r.Name+' )';
                    }
                }else if(descText != null ){
                    listDL.get(0).itemText = descText;
                }
                

                //add hearder Line to calculs in FH
                totalAmountOfLines += math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                if(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(listDL.get(0).transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(listDL.get(0).transactionCurrencyAmount);
                }
    
                newDH.DL=listDL;
                listDH.add(newDH);
                if( inv.RecordTypeId == RT_Avance ){//remplir map d'avance pour creer une DH opposite
                    mapDHAvancePerInvoice.put(inv,newDH);
                }
                recordsToUpdate.add(inv);
            }else{
                //on va tagger cette facture pour l'envoyer la prochaine fois
                recordsToBeTagged.add(inv);
            }
        }

        //add "retenue de garantie" lines comme des DHs
        if(mapRGLinesPerInvoice.size()>0){
            for( Invoice__c inv : mapRGLinesPerInvoice.keySet() ){
                Integer numberRG = 0;
                //chaque ligne "Retenue de garantie" donne 3 lignes (DH , "K1"Or"K2" et "S"or"A")
                for( InvoiceLine__c invLine : mapRGLinesPerInvoice.get(inv) ){
                    List<WR005_ResponseU3Wrapper.DL_Wrapper> listDL = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
                    Decimal htAmount = 0;
                    Decimal tvaAmount = 0;
                    if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                        htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                        htAmount = GetInvoiceU3Rest_newUtility.setFloorScale(htAmount);
                        if(invLine.TVACode__c != null){
                            tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                            tvaAmount = GetInvoiceU3Rest_newUtility.setFloorScale(tvaAmount);
                        }
                    }
                    Decimal montantTTC = ( htAmount + tvaAmount ) ;

                    // 1-- remplir DH ==================================================================================================
                    WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv); 
                    //change RefKey of this DH
                    newDH.referenceKey += '-RG';
                    if(numberRG > 0){
                        newDH.referenceKey += '-'+String.valueOf(numberRG);
                    } 

                    // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                    WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(1,inv);
                    
                    //remplir itemText
                    newDLHeader.itemText = invLine.FullDescription__c;

                    //change le ttc de K1OrK2 Line
                    if( inv.RecordTypeId == RT_AvoirInvoice ){//le cas d'avoir le ttc positif
                        if( invLine.TVACode__r.AutoLiquidation__c == true ){
                            newDLHeader.transactionCurrencyAmount = String.valueOf(htAmount) ;
                        }else{
                            newDLHeader.transactionCurrencyAmount = String.valueOf(montantTTC) ;
                        }
                    }else{//les autres factures et paiemntTech negatif
                        if( invLine.TVACode__r.AutoLiquidation__c == true ){
                            newDLHeader.transactionCurrencyAmount = '-' + String.valueOf(htAmount) ;
                        }else{
                            newDLHeader.transactionCurrencyAmount = '-' + String.valueOf(montantTTC) ;
                        }
                    }

                    //change methode de paiement =='a ne pas payer'
                    newDLHeader.paymentMethod = 'H';//'H':a ne pas payer//toCheck?
                    newDLHeader.partnerBank = null;
                    //add hearder Line to calculs in FH
                    totalAmountOfLines += math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount));
                    if(Decimal.valueOf(newDLHeader.transactionCurrencyAmount) < 0){
                        totalAmountForCreditSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                    }else{
                        totalAmountForDebitSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                    }
                    countOfTotalRecords++;
                    listDL.add(newDLHeader);

                    //3-- remplir DL 'retenue de garantie' =============================================================================
                    WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLs(2,inv,invLine);
                    //change refKey Of This DL
                    newDL.referenceKey1 = inv.Name +'-RG';
                    if(numberRG > 0){
                        newDL.referenceKey1 += '-'+String.valueOf(numberRG);
                    }
                    newDL.referenceKey1 += '-001';
                    listDL.add(newDL);
                    countOfTotalRecords++;
                    numberRG++;
                    totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                    if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                        totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                    }else{
                        totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                    }

                    // 4-- remplir DL de type WT
                    if(inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null){
                        for( SupplierEntity__c suppEnt : mapListSuppEntBySuppId.get(inv.Supplier__c) ){
                            if( inv.Entity__c != null && inv.Entity__c == suppEnt.Entity__c ){
                                WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = GetInvoiceU3Rest_newUtility.getMappingDLCaseOfWT(3,listDL,suppEnt);
                                listDL.add(newDL_WT);
                                countOfTotalRecords++;
                                break;
                            }
                        }
                    }
                    
                    newDH.DL=listDL;
                    listDH.add(newDH);
                }
            }
        }


        //add opposite "Avance" DH pour les factures avance
        if(mapDHAvancePerInvoice.size()>0){
            for( Invoice__c inv : mapDHAvancePerInvoice.keySet() ){
                
                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv);
                WR005_ResponseU3Wrapper.DH_Wrapper oldDH = mapDHAvancePerInvoice.get(inv);
                
                //change RefKey of this DH
                newDH.referenceKey += '-AV';

                
                if( oldDH != null && oldDH.DL != null && oldDH.DL.size()>0 ){
                    List<WR005_ResponseU3Wrapper.DL_Wrapper> newDls = GetInvoiceU3Rest_newUtility.cloneDLs(oldDH.DL);

                    //Changer le DLHeader
                    newDls.get(0).paymentMethod = 'H';//'a ne pas payer'
                    newDls.get(0).partnerBank = null;

                    //changer les montants 
                    Decimal trans = Decimal.valueOf(newDls.get(0).transactionCurrencyAmount);
                    trans *= -1;
                    newDls.get(0).transactionCurrencyAmount = String.valueOf(trans);

                    //add hearder Line to calculs in FH
                    totalAmountOfLines += math.abs(Decimal.valueOf(newDls.get(0).transactionCurrencyAmount));
                    if(Decimal.valueOf(newDls.get(0).transactionCurrencyAmount) < 0){
                        totalAmountForCreditSign += Decimal.valueOf(newDls.get(0).transactionCurrencyAmount);
                    }else{
                        totalAmountForDebitSign += Decimal.valueOf(newDls.get(0).transactionCurrencyAmount);
                    }
                    countOfTotalRecords++;
                    
                    //changer les ligne DL de type S 
                    if( newDls.size() > 1 ){
                        for( Integer i=1 ;i< newDls.size() ; i++ ){
                            //change refKey Of This DL
                            String referenceNum = String.valueOf(i).leftPad(3, '0');
                            newDls.get(i).referenceKey1 = inv.Name + '-AV-' +referenceNum;

                            //changer les signes des montants 
                            newDls.get(i).taxBaseAmountInDocumentCurrency = '-'+ newDls.get(i).taxBaseAmountInDocumentCurrency;//ht
                            newDls.get(i).taxAmountInDocumentCurrency = '-'+ newDls.get(i).taxAmountInDocumentCurrency;//montant tva
                            newDls.get(i).transactionCurrencyAmount = '-'+ newDls.get(i).transactionCurrencyAmount;//ttc

                            countOfTotalRecords++;
                            totalAmountOfLines += math.abs(Decimal.valueOf(newDls.get(i).transactionCurrencyAmount));
                            if(Decimal.valueOf(newDls.get(i).transactionCurrencyAmount) < 0){
                                totalAmountForCreditSign += Decimal.valueOf(newDls.get(i).transactionCurrencyAmount);
                            }else{
                                totalAmountForDebitSign += Decimal.valueOf(newDls.get(i).transactionCurrencyAmount);
                            }
                        }
                    }
                    newDH.DL = newDls;
                    listDH.add(newDH);
                }
            } 
        } 

        //#CH01 : Start
        /** add "RAS" calcul for physique Supplier (10% à l'etat de total HT) */
        if(mapPhysiqueRASLinesPerInvoice.size()>0){
            Integer percentPhysiqueRAS = Integer.valueOf(mapFixedValues.get('percentPhysiqueRAS'));

            for( Invoice__c inv : mapPhysiqueRASLinesPerInvoice.keySet() ){
                
                Decimal totalHTAmount = 0;

                for( InvoiceLine__c invLine : mapPhysiqueRASLinesPerInvoice.get(inv) ){
                    Decimal htAmount = 0;
                    if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                        htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                        htAmount = GetInvoiceU3Rest_newUtility.setFloorScale(htAmount);
                    }
                    totalHTAmount += htAmount;
                }
                
                //************ "RAS" logic donne 3 lignes (DH , "K1"Or"K2" et "S") *******************
                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasPhy = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
                Decimal montantRAS = ( totalHTAmount * percentPhysiqueRAS) / 100;
                montantRAS = GetInvoiceU3Rest_newUtility.setFloorScale(montantRAS);
                

                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv); 
                //change RefKey of this DH
                newDH.referenceKey += '-RAS';

                // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(1,inv);

                //remplir itemText
                //newDLHeader.itemText = mapPhysiqueRASLinesPerInvoice.get(inv).get(0).FullDescription__c; //toDo :
                newDLHeader.itemText = inv.Name+'- Ligne RAS';
                //change le ttc de K1OrK2 Line
                if( inv.RecordTypeId == RT_AvoirInvoice ){//le cas d'avoir le ttc negatif
                    newDLHeader.transactionCurrencyAmount = '-' + String.valueOf(montantRAS);
                }else{//les autres factures positif
                    newDLHeader.transactionCurrencyAmount = String.valueOf(montantRAS) ;
                }

                //change methode de paiement =='a ne pas payer' //toDo :
                /* newDLHeader.paymentMethod = 'H';//'H':a ne pas payer//toCheck?
                newDLHeader.partnerBank = null; */
                
                //add hearder Line to calculs in FH
                totalAmountOfLines += math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount));
                if(Decimal.valueOf(newDLHeader.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }
                countOfTotalRecords++;
                listDLRasPhy.add(newDLHeader);

                //3-- remplir DL de type S =============================================================================
                //to check 
                WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLTypeS_RAS(2,inv,montantRAS); //toDo : invLine check??

                totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                }

                listDLRasPhy.add(newDL);
                countOfTotalRecords++;

                // 4-- remplir DL de type WT
                if(inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null){
                    for( SupplierEntity__c suppEnt : mapListSuppEntBySuppId.get(inv.Supplier__c) ){
                        if( inv.Entity__c != null && inv.Entity__c == suppEnt.Entity__c ){
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = GetInvoiceU3Rest_newUtility.getMappingDLCaseOfWT(3,listDLRasPhy,suppEnt);
                            listDLRasPhy.add(newDL_WT);
                            countOfTotalRecords++;
                            break;
                        }
                    }
                }
                
                newDH.DL=listDLRasPhy;
                listDH.add(newDH);
            }
        }

        /** add "RAS" calcul for auto-entrepreneur Supplier (30% à l'etat de total HT) */
        if(mapAutoEntrepreneurRASLinesPerInvoice.size()>0){
            Integer percentAutoEntrepreneurRAS = Integer.valueOf(mapFixedValues.get('percentAutoEntrepreneurRAS'));
            
            for( Invoice__c inv : mapAutoEntrepreneurRASLinesPerInvoice.keySet() ){
                
                Decimal totalHTAmount = 0;
                for( InvoiceLine__c invLine : mapAutoEntrepreneurRASLinesPerInvoice.get(inv) ){
                    Decimal htAmount = 0;
                    if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                        htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                        htAmount = GetInvoiceU3Rest_newUtility.setFloorScale(htAmount);
                    }
                    totalHTAmount += htAmount;
                }

                Decimal oldSupplierCA = inv.Tech_CurrentCAInStatusValide__c - totalHTAmount;
                Decimal montantRAS;

                if(oldSupplierCA < AUTO_ENTREPRENEUR_MONTANT_CA){
                    //extra ht amount after 80000 DH
                    Decimal montantHTExtra = inv.Tech_CurrentCAInStatusValide__c - AUTO_ENTREPRENEUR_MONTANT_CA;
                    montantRAS = ( montantHTExtra * percentAutoEntrepreneurRAS) / 100;
                }else{
                    montantRAS = ( totalHTAmount * percentAutoEntrepreneurRAS) / 100;
                }
                montantRAS = GetInvoiceU3Rest_newUtility.setFloorScale(montantRAS);

                
                //************ "RAS" logic donne 3 lignes (DH , "K1"Or"K2" et "S") *******************
                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasAuto = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();

                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv); 
                //change RefKey of this DH
                newDH.referenceKey += '-RAS';

                // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(1,inv);

                //remplir itemText
                //newDLHeader.itemText = mapAutoEntrepreneurRASLinesPerInvoice.get(inv).get(0).FullDescription__c; //toDo :
                newDLHeader.itemText = inv.Name+'- Ligne RAS';
                //change le ttc de K1OrK2 Line
                if( inv.RecordTypeId == RT_AvoirInvoice ){//le cas d'avoir le ttc negatif
                    newDLHeader.transactionCurrencyAmount = '-' + String.valueOf(montantRAS);
                }else{//les autres factures positif
                    newDLHeader.transactionCurrencyAmount = String.valueOf(montantRAS) ;
                }

                //change methode de paiement =='a ne pas payer' //toDo :
                /* newDLHeader.paymentMethod = 'H';//'H':a ne pas payer//toCheck?
                newDLHeader.partnerBank = null; */
                
                //add hearder Line to calculs in FH
                totalAmountOfLines += math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount));
                if(Decimal.valueOf(newDLHeader.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }
                countOfTotalRecords++;
                listDLRasAuto.add(newDLHeader);

                //3-- remplir DL de type S =============================================================================
                //to check 
                WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLTypeS_RAS(2,inv,montantRAS); //toDo : invLine check??

                totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                }

                listDLRasAuto.add(newDL);
                countOfTotalRecords++;

                // 4-- remplir DL de type WT
                if(inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null){
                    for( SupplierEntity__c suppEnt : mapListSuppEntBySuppId.get(inv.Supplier__c) ){
                        if( inv.Entity__c != null && inv.Entity__c == suppEnt.Entity__c ){
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = GetInvoiceU3Rest_newUtility.getMappingDLCaseOfWT(3,listDLRasAuto,suppEnt);
                            listDLRasAuto.add(newDL_WT);
                            countOfTotalRecords++;
                            break;
                        }
                    }
                }
                
                newDH.DL=listDLRasAuto;
                listDH.add(newDH);
            }
        }
        //#CH01 : End


        //#CH02: Start
        /**add "RAS" calcul for fournisseur Bien & Travaux, Prestataire De Service (Personnes physique) */
        System.debug('Size of mapFournisseurBT_PSRASLinesPerInvoice : '+mapFournisseurBT_PSRASLinesPerInvoice.size());
        if(mapFournisseurBT_PSRASLinesPerInvoice.size()>0){
            for( Invoice__c inv : mapFournisseurBT_PSRASLinesPerInvoice.keySet() ){
        
                Decimal tech_montantRasBT  = inv.tech_montantRasBT__c != null ? inv.tech_montantRasBT__c : 0;
                tech_montantRasBT = GetInvoiceU3Rest_newUtility.setFloorScale(tech_montantRasBT);
                System.debug('MontantRAS facture Bien et Travaux : '+tech_montantRasBT);
                Decimal tech_montantRasPs  = inv.tech_montantRasPs__c != null ? inv.tech_montantRasPs__c : 0;
                tech_montantRasPs= GetInvoiceU3Rest_newUtility.setFloorScale(tech_montantRasPs);
                System.debug('MontantRAS facture Prestation de service : '+tech_montantRasPs);
                
                Decimal montantRas =  tech_montantRasBT + tech_montantRasPs;
                if(montantRAS > 0){
                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasPhyPS = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv); 
                //change RefKey of this DH (ras tva loif 2024)
                newDH.referenceKey += '-TVA';

                // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(1,inv);

                //remplir itemText
                //newDLHeader.itemText = mapPhysiqueRASLinesPerInvoice.get(inv).get(0).FullDescription__c; //toDo :
                newDLHeader.itemText =   mapFournisseurBT_PSRASLinesPerInvoice.get(inv).get(0).FullDescription__c;   //  inv.Name+'- Ligne RAS Fournisseur Bien';
                //change le ttc de K1OrK2 Line
                if( inv.RecordTypeId == RT_AvoirInvoice ){//le cas d'avoir l    e ttc negatif
                    newDLHeader.transactionCurrencyAmount = '-' + String.valueOf(montantRAS);
                }else{//les autres factures positif
                    newDLHeader.transactionCurrencyAmount = String.valueOf(montantRAS) ;
                }

                //change methode de paiement =='a ne pas payer' //toDo :
                /* newDLHeader.paymentMethod = 'H';//'H':a ne pas payer//toCheck?
                newDLHeader.partnerBank = null; */
                
                //add hearder Line to calculs in FH
                totalAmountOfLines += math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount));
                if(Decimal.valueOf(newDLHeader.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                }
                countOfTotalRecords++;
                listDLRasPhyPS.add(newDLHeader);

                //3-- remplir DL de type S =============================================================================
                //to check 
                WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLTypeS_RAS_loif(2,inv,montantRAS); //toDo : invLine check??

                totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                }

                listDLRasPhyPS.add(newDL);
                countOfTotalRecords++;

                // 4-- remplir DL de type WT
                if(inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null){
                    for( SupplierEntity__c suppEnt : mapListSuppEntBySuppId.get(inv.Supplier__c) ){
                        if( inv.Entity__c != null && inv.Entity__c == suppEnt.Entity__c ){
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = GetInvoiceU3Rest_newUtility.getMappingDLCaseOfWT(3,listDLRasPhyPS,suppEnt);
                            listDLRasPhyPS.add(newDL_WT);
                            countOfTotalRecords++;
                            break;
                        }
                    }
                }
                
                newDH.DL=listDLRasPhyPS;
                listDH.add(newDH);
                System.debug('les factures Prestation de service, Bien et Travaux=> traitement RAS done');
                }
            }

        }
        //#CH02: End
              //CH03: Start 
              System.debug('Size of mapCimaCaisseLinesPerInvoice: '+mapCimaCaisseLinesPerInvoice.size()); 
              if(mapCimaCaisseLinesPerInvoice.size()>0){
                  for( Invoice__c inv : mapCimaCaisseLinesPerInvoice.keySet() ){
      
                      List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLCaisse = new List<WR005_ResponseU3Wrapper.DL_Wrapper>(); 
                      // 1-- remplir DH
                      WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv);
                      Integer itemNum = 1; 
                      //change RefKey of this DH(add Caisse)
                      newDH.referenceKey += '-CSS';
          
                      // 2-- remplir DL header (K1 Ou K2) : ...
                      //WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(1,inv);
                      WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(itemNum,inv);
                      //remplir itemText
                      newDLHeader.itemText = mapCimaCaisseLinesPerInvoice.get(inv).get(0).FullDescription__c;   //  inv.Name+'- Ligne RAS Fournisseur Bien';
                      //change le ttc de K1OrK2 Line
                      //Facture Caisse
                      //Line Debit
                      newDLHeader.transactionCurrencyAmount = String.valueOf(math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount)));               
                      //add hearder Line to calculs in FH
                      totalAmountOfLines += math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount));
                      if(Decimal.valueOf(newDLHeader.transactionCurrencyAmount) < 0){
                          totalAmountForCreditSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                      }else{
                          totalAmountForDebitSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                      }
                      countOfTotalRecords++;
                      itemNum++;
                      listDLCaisse.add(newDLHeader);
      
                      for(InvoiceLine__c invLine : mapCimaCaisseLinesPerInvoice.get(inv)){
                      //4-- remplir ligne de type A ou S
                      WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLsCaisse_Cima(itemNum,inv,invLine);
          
                      listDLCaisse.add(newDL);
                      countOfTotalRecords++;
                      itemNum++;
                      totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                      if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                          totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                      }else{
                          totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                      }            
                      }
      
                      // 4-- remplir DL de type WT
                       if(inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null){
                          for( SupplierEntity__c suppEnt : mapListSuppEntBySuppId.get(inv.Supplier__c) ){
                              if( inv.Entity__c != null && inv.Entity__c == suppEnt.Entity__c ){
                                  WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = GetInvoiceU3Rest_newUtility.getMappingDLCaseOfWT(3,listDLCaisse,suppEnt);
                                  listDLCaisse.add(newDL_WT);
                                  countOfTotalRecords++;
                                  break;
                              }
                          }
                      }
                      
                      newDH.DL=listDLCaisse;
                      listDH.add(newDH);
                 }
              }
              //CH03: End
            //CH03: Start
            //RAS CIMA
            if(mapCimaRASPerInvoice.size()>0){
                System.debug('inside cima ras map');
                for( Invoice__c inv : mapCimaRASPerInvoice.keySet() ){
                    String Country = inv.Supplier__r.Country__c;
                    //Code de la retenue à la source
                    String What = inv.Supplier__r.WHTCode__c;
                    Decimal percentRAS = Decimal.valueOf(mapRASFixedValues.get(What).Ras_precentage__c);
                   
                    Decimal totalHTAmount = 0;
                    Decimal TotalTvaAmount = 0;
    
                    for( InvoiceLine__c invLine : mapCimaRASPerInvoice.get(inv) ){
                        Decimal htAmount = 0;
                        Decimal tvaAmount = 0;
                        if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                            htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                            htAmount = GetInvoiceU3Rest_newUtility.setFloorScale(htAmount);
                            if(invLine.TVACode__c != null){
                                tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                                tvaAmount = GetInvoiceU3Rest_newUtility.setFloorScale(tvaAmount);
                            }
                        }
                        totalHTAmount += htAmount;
                        TotalTvaAmount+=tvaAmount;
                    }
    
                    Decimal montantRAS = (totalHTAmount * percentRAS) / 100;
                    montantRAS = GetInvoiceU3Rest_newUtility.setFloorScale(montantRAS);
                    if(montantRAS > 0){              
                    //************ "RAS" logic donne 3 lignes (DH , "K1"Or"K2" et "S") *******************
                    List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasPhy = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();

                    // 1-- remplir DH ==================================================================================================
                    WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv); 
                    //change RefKey of this DH
                    newDH.referenceKey += '-RAS';
    
                    // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                    WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(1,inv);
    
                    //remplir itemText
                    newDLHeader.itemText = inv.Name+'-RAS';
                    //change le ttc de K1OrK2 Line
                    if( inv.RecordTypeId == RT_AvoirInvoice ){//le cas d'avoir le ttc negatif
                        newDLHeader.transactionCurrencyAmount = '-' + String.valueOf(montantRAS);
                    }else{//les autres factures positif
                        newDLHeader.transactionCurrencyAmount = String.valueOf(montantRAS) ;
                    }
    
                    //change methode de paiement =='a ne pas payer' //toDo :
                    /* newDLHeader.paymentMethod = 'H';//'H':a ne pas payer//toCheck?
                    newDLHeader.partnerBank = null; */
                    
                    //add hearder Line to calculs in FH
                    totalAmountOfLines += math.abs(Decimal.valueOf(newDLHeader.transactionCurrencyAmount));
                    if(Decimal.valueOf(newDLHeader.transactionCurrencyAmount) < 0){
                        totalAmountForCreditSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                    }else{
                        totalAmountForDebitSign += Decimal.valueOf(newDLHeader.transactionCurrencyAmount);
                    }
                    countOfTotalRecords++;
                    listDLRasPhy.add(newDLHeader);
    
                    //3-- remplir DL de type S =============================================================================
                    //to check 
                    WR005_ResponseU3Wrapper.DL_Wrapper newDL = GetInvoiceU3Rest_newUtility.getMappingDLTypeS_RAS_CIMA(2,inv,montantRAS); //toDo : invLine check??
    
                    totalAmountOfLines += math.abs(Decimal.valueOf(newDL.transactionCurrencyAmount));
                    if(Decimal.valueOf(newDL.transactionCurrencyAmount) < 0){
                        totalAmountForCreditSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                    }else{
                        totalAmountForDebitSign += Decimal.valueOf(newDL.transactionCurrencyAmount);
                    }
    
                    listDLRasPhy.add(newDL);
                    countOfTotalRecords++;
    
                    // 4-- remplir DL de type WT
                    if(inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null){
                        for( SupplierEntity__c suppEnt : mapListSuppEntBySuppId.get(inv.Supplier__c) ){
                            if( inv.Entity__c != null && inv.Entity__c == suppEnt.Entity__c ){
                                WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = GetInvoiceU3Rest_newUtility.getMappingDLCaseOfWT(3,listDLRasPhy,suppEnt);
                                listDLRasPhy.add(newDL_WT);
                                countOfTotalRecords++;
                                break;
                            }
                        }
                    }
                    
                    newDH.DL=listDLRasPhy;
                    listDH.add(newDH);
                    System.debug('End Invoice Cima');
                    }
                }
            }
            //CH03:END

        System.debug('***************************************============ Fin ListInvoices ============***************************************');

        //Calcul totals in <<FH>> qst : prendre les valeurs de A et S seulement pour ce calcul??
        resp.FH.totalAmountOfLines = String.valueOf(totalAmountOfLines);//??
        resp.FH.totalAmountForCreditSign = String.valueOf(totalAmountForCreditSign);//??
        resp.FH.totalAmountForDebitSign = String.valueOf(totalAmountForDebitSign);//??

        if(listDH.size() > 0){
            resp.FH.DH=listDH; 
            resp.FH.countOfDocumentHeaders = String.valueOf(listDH.size()); 
            resp.FH.countOfDataRecords = String.valueOf(listDH.size() + countOfTotalRecords );
        }else{
            resp.FH.countOfDocumentHeaders = '0';
            resp.FH.countOfDataRecords = '1'; 
        }

        //update les factures et paiementTechs envoyer a SAP (le field TECH_StatusSentToSAP__c='Envoyer à SAP')
        GetInvoiceU3Rest_newUtility.updateElementsSendedToSAP(recordsToUpdate);
        //update les factures et paiementTechs  (le field TECH_TaggedRecordToSend__c='true')
        GetInvoiceU3Rest_newUtility.updateTaggedElementsToSend(recordsToBeTagged);

        return resp;
    }



    
    

    

}