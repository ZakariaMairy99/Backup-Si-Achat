/**
 * @author ANISS MBARKI
 * @date Création 16/09/2020
 * @description
 * @Historique : 
 *  #CH01 : 01/02/2023 -- Evolution PLF 2023 
 *  #CH02 : 13/05/2024 -- Evolution LF 2024 TVA
 *  #Last Modification: YAHYA JAMALDINE, REDA MIHERADI.
 */
@RestResource(urlMapping='/invoices/*')
global with sharing class GetInvoicesU3Rest {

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

        List<WR005_ResponseU3Wrapper.Error> errors = checkRequest(requestRecord);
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
        List<TechnicalPayment__c> lstTechPaimts = EM037_TechnicalPayment.getListByFilters(getSoqlFilter(requestRecord,''));
        for(TechnicalPayment__c techPaimt : lstTechPaimts){
            if( ( techPaimt.Supplier__r.RecordTypeId == RT_PassengerSupplier && techPaimt.Supplier__r.BlockSendToSAP__c == false ) || ( techPaimt.Supplier__r.TECH_SendedToSap__c == true && techPaimt.Supplier__r.BlockSendToSAP__c == false && techPaimt.Supplier__r.TECH_SapSentDateSupplier__c != null && techPaimt.Supplier__r.TECH_SapSentDateSupplier__c != Date.Today() ) ){
                // 1-- remplir DH
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(techPaimt);
                
                // 2-- remplir DLs K1/K2 Line and S Line
                List<WR005_ResponseU3Wrapper.DL_Wrapper> newDLsList = getMappingDLsCaseOfPaiementTech(techPaimt);//cette liste contient deux element (une ligne K1 ou k2) et (une ligne S)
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
        List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters(getSoqlFilter(requestRecord,'Invoice__c'));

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
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv);
                Integer itemNum = 1; 
    
                // 2-- remplir DL header (K1 Ou K2) : ...
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(itemNum,inv);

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
                        htAmount = setFloorScale(htAmount);
                        if(invLine.TVACode__c != null){
                            tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                            tvaAmount = setFloorScale(tvaAmount);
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
                                WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLs(itemNum,inv,invLine);
        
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
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLs(itemNum,inv,invLine);
    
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
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(itemNum,listDL,suppEnt); 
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
                        htAmount = setFloorScale(htAmount);
                        if(invLine.TVACode__c != null){
                            tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                            tvaAmount = setFloorScale(tvaAmount);
                        }
                    }
                    Decimal montantTTC = ( htAmount + tvaAmount ) ;

                    // 1-- remplir DH ==================================================================================================
                    WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv); 
                    //change RefKey of this DH
                    newDH.referenceKey += '-RG';
                    if(numberRG > 0){
                        newDH.referenceKey += '-'+String.valueOf(numberRG);
                    } 

                    // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                    WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(1,inv);
                    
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
                    WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLs(2,inv,invLine);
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
                                WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(3,listDL,suppEnt);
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

        //add "RAS" lines comme des DHs
        /* if(mapRASLinesPerInvoice.size()>0){
            for( Invoice__c inv : mapRASLinesPerInvoice.keySet() ){
                Integer numberRAS = 0;
                //chaque ligne "RAS" donne 3 lignes (DH , "K1"Or"K2" et "S"or"A")
                for( InvoiceLine__c invLine : mapRASLinesPerInvoice.get(inv) ){
                    List<WR005_ResponseU3Wrapper.DL_Wrapper> listDL = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
                    Decimal htAmount = 0;
                    Decimal tvaAmount = 0;
                    if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                        htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                        htAmount = setFloorScale(htAmount);
                        if(invLine.TVACode__c != null){
                            tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                            tvaAmount = setFloorScale(tvaAmount);
                        }
                    }
                    Decimal montantTTC = ( htAmount + tvaAmount ) ;

                    // 1-- remplir DH ==================================================================================================
                    WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv); 
                    //change RefKey of this DH
                    newDH.referenceKey += '-RAS';
                    if(numberRAS > 0){
                        newDH.referenceKey += '-'+String.valueOf(numberRAS);
                    } 

                    // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                    WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(1,inv);
                    
                    //remplir default vendorId for RAS
                    if(inv.Country__c != null){
                        String countryCode = inv.Country__c;
                        newDLHeader.vendorNo = mapFixedValues.get('defaultVendorIdForRAS_'+countryCode);
                    }
                    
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
                    newDLHeader.paymentMethod = 'H';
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

                    //3-- remplir DL 'RAS' =============================================================================
                    WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLs(2,inv,invLine);
                    //change refKey Of This DL
                    newDL.referenceKey1 = inv.Name +'-RAS';
                    if(numberRAS > 0){
                        newDL.referenceKey1 += '-'+String.valueOf(numberRAS);
                    }
                    newDL.referenceKey1 += '-001';
                    listDL.add(newDL);
                    countOfTotalRecords++;
                    numberRAS++;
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
                                WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(3,listDL,suppEnt);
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
        } */

        //add opposite "Avance" DH pour les factures avance
        if(mapDHAvancePerInvoice.size()>0){
            for( Invoice__c inv : mapDHAvancePerInvoice.keySet() ){
                
                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv);
                WR005_ResponseU3Wrapper.DH_Wrapper oldDH = mapDHAvancePerInvoice.get(inv);
                
                //change RefKey of this DH
                newDH.referenceKey += '-AV';

                
                if( oldDH != null && oldDH.DL != null && oldDH.DL.size()>0 ){
                    List<WR005_ResponseU3Wrapper.DL_Wrapper> newDls = cloneDLs(oldDH.DL);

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
                        htAmount = setFloorScale(htAmount);
                    }
                    totalHTAmount += htAmount;
                }
                
                //************ "RAS" logic donne 3 lignes (DH , "K1"Or"K2" et "S") *******************
                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasPhy = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
                Decimal montantRAS = ( totalHTAmount * percentPhysiqueRAS) / 100;
                montantRAS = setFloorScale(montantRAS);
                

                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv); 
                //change RefKey of this DH
                newDH.referenceKey += '-RAS';

                // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(1,inv);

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
                WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLTypeS_RAS(2,inv,montantRAS); //toDo : invLine check??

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
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(3,listDLRasPhy,suppEnt);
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
                        htAmount = setFloorScale(htAmount);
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
                montantRAS = setFloorScale(montantRAS);

                
                //************ "RAS" logic donne 3 lignes (DH , "K1"Or"K2" et "S") *******************
                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasAuto = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();

                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv); 
                //change RefKey of this DH
                newDH.referenceKey += '-RAS';

                // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(1,inv);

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
                WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLTypeS_RAS(2,inv,montantRAS); //toDo : invLine check??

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
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(3,listDLRasAuto,suppEnt);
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
                tech_montantRasBT = setFloorScale(tech_montantRasBT);
                System.debug('MontantRAS facture Bien et Travaux : '+tech_montantRasBT);
                Decimal tech_montantRasPs  = inv.tech_montantRasPs__c != null ? inv.tech_montantRasPs__c : 0;
                tech_montantRasPs= setFloorScale(tech_montantRasPs);
                System.debug('MontantRAS facture Prestation de service : '+tech_montantRasPs);
                
                Decimal montantRas =  tech_montantRasBT + tech_montantRasPs;
                if(montantRAS > 0){
                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasPhyPS = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
                // 1-- remplir DH ==================================================================================================
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv); 
                //change RefKey of this DH (ras tva loif 2024)
                newDH.referenceKey += '-TVA';

                // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(1,inv);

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
                WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLTypeS_RAS_loif(2,inv,montantRAS); //toDo : invLine check??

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
                            WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(3,listDLRasPhyPS,suppEnt);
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
                      WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv);
                      Integer itemNum = 1; 
                      //change RefKey of this DH(add Caisse)
                      newDH.referenceKey += '-CSS';
          
                      // 2-- remplir DL header (K1 Ou K2) : ...
                      //WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(1,inv);
                      WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(itemNum,inv);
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
                      WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLsCaisse_Cima(itemNum,inv,invLine);
          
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
                                  WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(3,listDLCaisse,suppEnt);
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
                            htAmount = setFloorScale(htAmount);
                            if(invLine.TVACode__c != null){
                                tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                                tvaAmount = setFloorScale(tvaAmount);
                            }
                        }
                        totalHTAmount += htAmount;
                        TotalTvaAmount+=tvaAmount;
                    }
    
                    Decimal montantRAS = (totalHTAmount * percentRAS) / 100;
                    montantRAS = setFloorScale(montantRAS);
                    if(montantRAS > 0){              
                    //************ "RAS" logic donne 3 lignes (DH , "K1"Or"K2" et "S") *******************
                    List<WR005_ResponseU3Wrapper.DL_Wrapper> listDLRasPhy = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();

                    // 1-- remplir DH ==================================================================================================
                    WR005_ResponseU3Wrapper.DH_Wrapper newDH = getMappingDH(inv); 
                    //change RefKey of this DH
                    newDH.referenceKey += '-RAS';
    
                    // 2-- remplir DL header (K1 Ou K2) : ===============================================================================
                    WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = getMappingDLHeader(1,inv);
    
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
                    WR005_ResponseU3Wrapper.DL_Wrapper newDL = getMappingDLTypeS_RAS_CIMA(2,inv,montantRAS); //toDo : invLine check??
    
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
                                WR005_ResponseU3Wrapper.DL_Wrapper newDL_WT = getMappingDLCaseOfWT(3,listDLRasPhy,suppEnt);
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
        updateElementsSendedToSAP(recordsToUpdate);
        //update les factures et paiementTechs  (le field TECH_TaggedRecordToSend__c='true')
        updateTaggedElementsToSend(recordsToBeTagged);

        return resp;
    }

    @TestVisible
    private static List<WR005_ResponseU3Wrapper.DL_Wrapper> getMappingDLsCaseOfPaiementTech(TechnicalPayment__c techPaimt){
        List<WR005_ResponseU3Wrapper.DL_Wrapper> dlList = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
        //1==> remplir k1/ k2 line 
        dlList.add( getMappingDLHeader(1,techPaimt) );

        //2==> remplir une ligne de type S
        WR005_ResponseU3Wrapper.DL_Wrapper newDLTypeS = new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDLTypeS.dataGroupIndicator = 'S';
        newDLTypeS.costCenter = techPaimt.CostCenter__r.CostCenterCode__c;
        newDLTypeS.glAccount = techPaimt.PurchaseFamilyCode__r.GeneralLedger__c;//Compte comptable dans Code famille achat
        newDLTypeS.transactionType = mapFixedValues.get('transactionType');//Fixed Value : « F15 » for S,K1,K2 and empty for other grps
        newDLTypeS.item = '2';
        newDLTypeS.itemText = techPaimt.Comment__c;
        newDLTypeS.vatCode = techPaimt.TVACode__r.VATCodeNumber__c;//zz
        newDLTypeS.referenceKey1 = techPaimt.Name + '-001'; //salesforceInvoice name or id ??

        Decimal htAmount = setFloorScale(techPaimt.HTAmount__c);
        Decimal tvaAmount = 0 ;
        if( techPaimt.TVACode__c != null ){
            tvaAmount = (htAmount * (Decimal)techPaimt.TVACode__r.VAT__c ) / 100;
            tvaAmount = setFloorScale(tvaAmount);
        } 
        Decimal montantTTC = htAmount + tvaAmount;

        newDLTypeS.taxBaseAmountInDocumentCurrency =String.valueOf(htAmount);//ht
        newDLTypeS.taxAmountInDocumentCurrency = String.valueOf(tvaAmount);//montant tva
        newDLTypeS.transactionCurrencyAmount = String.valueOf(montantTTC) ;//ttc

        //le cas de tva autoliquide
        if(techPaimt.TVACode__r.AutoLiquidation__c == true){
            //mettre le montantHt dans le DLheader(K1OrK2) au lieu de ttc
            dlList.get(0).transactionCurrencyAmount = '-' + String.valueOf(htAmount);
        }
        
        dlList.add(setNullValueToRestOfDLs(newDLTypeS));
        
        return dlList;
    }

    @TestVisible
    private static List<WR005_ResponseU3Wrapper.Error> checkRequest( WR004_RequestU3Wrapper requestRecord ) {
        List<WR005_ResponseU3Wrapper.Error> errors = new List<WR005_ResponseU3Wrapper.Error>();
        if( requestRecord.fromDate == null || requestRecord.fromDate == '' ){
            //Error Code : 0001  
            WR005_ResponseU3Wrapper.Error err = new WR005_ResponseU3Wrapper.Error('0001',String.format(Label.RestEmptyFieldErrorMsg, new List<String>{'fromDate'})); 
            errors.add(err);
        }else{
            try{
                DateTime dt = Datetime.valueOf(requestRecord.fromDate);
            }catch(Exception e){
                //Error Code : 0002
                WR005_ResponseU3Wrapper.Error err = new WR005_ResponseU3Wrapper.Error('0002',String.format(Label.RestInvalidDateErrorMsg, new List<String>{'fromDate'})); 
                errors.add(err);
            }
        }
        return errors;
    }

    private static String getSoqlFilter(WR004_RequestU3Wrapper requestFilter , String objName){
        List<String> filterLst = new List<String>();
        System.debug('FromDate in POST Request ================*******************************************');
        System.debug(requestFilter.fromDate);
        
        DateTime dt = Datetime.valueOf(requestFilter.fromDate);
        
        System.debug('FromDate after changement To GMT ================*******************************************');
        System.debug(dt.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));
          
        if(objName == 'Invoice__c'){
             filterLst.add(
                '(RecordTypeId != \'' + EM012_Invoice.RT_Caisse + '\'' +
                ' OR (RecordTypeId =\'' + EM012_Invoice.RT_Caisse + '\' AND Supplier__r.IsFournisseurCaisse__c = true AND Supplier__r.Country__c IN (\'CM\', \'CI\', \'GA\', \'SN\')))'
            );
            //filterLst.add('RecordTypeId !=\''+EM012_Invoice.RT_Avance+'\'');///different de avance
        }
        filterLst.add('TECH_StatusSentToSAP__c =\''+EM012_Invoice.STATUS_SAP_TO_SEND+'\'');
        filterLst.add('Status__c =\''+EM012_Invoice.STATUS_VALIDEE+'\'');
        String condition1 = String.join(filterLst, ' AND ' );

        List<String> filterLstForSecondCond = new List<String>();
        filterLstForSecondCond.add('LastModifiedDate >= '+dt.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));
        filterLstForSecondCond.add('TECH_TaggedRecordToSend__c = true');
        String condition2 = String.join(filterLstForSecondCond, ' OR ' );
		System.debug('querry condition : '+ condition1 + ' AND (' + condition2 + ')');
        return condition1 + ' AND (' + condition2 + ')';
    }

    @TestVisible
    private static String dateToU3DateFormat(Date input){
        if(input != null){
            Datetime output = input;
            return output.format('yyyyMMdd');
        }else{
            return null;
        }
    }

    @TestVisible
    private static WR005_ResponseU3Wrapper.DH_Wrapper getMappingDH(SObject obj){
        
        WR005_ResponseU3Wrapper.DH_Wrapper newDH =new WR005_ResponseU3Wrapper.DH_Wrapper();
        
        if(obj.getsObjectType() == Invoice__c.sObjectType){
            newDH.headerText = (String)obj.get('SupplierInvoiceNumber__c');//Local Invoice Number In Salesforce??
            newDH.documentDate = dateToU3DateFormat((Date)obj.get('InvoiceDate__c'));

            if( ((String)obj.get('RecordTypeId')) == RT_AvoirInvoice ){
                newDH.documentType = mapFixedValues.get('transactionTypeCreditNote');//KJ
            }else{ 
                newDH.documentType = mapFixedValues.get('transactionTypeInvoice');//KR
            }

        }else{
            newDH.headerText = (String)obj.get('Name');
            newDH.documentDate = dateToU3DateFormat((Date)obj.get('TechnicalPaymentDate__c'));
            newDH.documentType = mapFixedValues.get('transactionTypeInvoice');// « KJ » for Credit Note and « KR » for Invoice and TechnicalPaiement ??
        }

        if(obj.get('TECH_RefKeySap__c') == null){
            newDH.referenceKey = (String)obj.get('Name');//Invoice Number from the supplier??
        }else{
            String oldRefKey = (String)obj.get('TECH_RefKeySap__c');
            String namePost = (String)obj.get('Name');
            String subsNumber = oldRefKey.remove(namePost);
            if(subsNumber == ''){
                namePost += '-1';
            }else{
                Integer index = Integer.valueof(subsNumber.remove('-'));
                index++;
                namePost += '-'+ index;
            }
            newDH.referenceKey = namePost;
        }

        newDH.companyCode = (String)obj.getSObject('Entity__r').get('EntityCode__c');
        newDH.transactionOrDocumentCurrencyCode = (String)obj.get('CurrencyIsoCode');
        newDH.companyCurrencyCode = (String)obj.getSObject('Entity__r').get('CurrencyIsoCode');
        //newDH.postingDate = dateToU3DateFormat((Date)obj.get('PostingDate__c'));
        newDH.postingDate = dateToU3DateFormat(System.today());

        //null values
        newDH.ledgerGroup = null;
        newDH.translationDate = null;

        return newDH;        
    }

    @TestVisible
    private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLHeader(Integer itemNum, SObject obj){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        if( ((String)obj.getSObject('Supplier__r').get('RecordTypeId')) == RT_PassengerSupplier ){
            
            /************************************************ K2 Case **********************************************/
            newDL.dataGroupIndicator = 'K2';
            newDL.vendorTitle = (String)obj.getSObject('Supplier__r').get('Gender__c');
            newDL.vendorName1 = (String)obj.getSObject('Supplier__r').get('Name');
            newDL.vendorName2 = (String)obj.getSObject('Supplier__r').get('OtherName__c');
            newDL.vendorStreet = (String)obj.getSObject('Supplier__r').get('BillingStreet');
            newDL.vendorCity = (String)obj.getSObject('Supplier__r').get('BillingCity');
            //newDL.vendorPoBox = inv.Supplier__r.;//??
            newDL.vendorPostalCode = (String)obj.getSObject('Supplier__r').get('BillingPostalCode');
            newDL.vendorCountry = (String)obj.getSObject('Supplier__r').get('BillingCountryCode__c');
            newDL.vendorRegion = (String)obj.getSObject('Supplier__r').get('Billingstate');

            newDL.vendorTaxNumber1 = (String)obj.getSObject('Supplier__r').get('FiscalIdentifier__c');//N° Siret??
            if(newDL.vendorCountry == 'MA'){
                newDL.vendorTaxNumber2 = (String)obj.getSObject('Supplier__r').get('PatentNumber__c');//N° Siren??
                newDL.vendorVATRegNumber = (String)obj.getSObject('Supplier__r').get('RC__c');//??
            }

            newDL.vendorIban = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('IBANCode__c'));
            newDL.vendorBankAccount = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('AccountNumber__c'));
            newDL.vendorBankKey = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('BankKey__c'));
            newDL.vendorBankCountryKey = (String)obj.getSObject('Supplier__r').get('BankCountry__c');
            newDL.vendorBankControlKey = ObjectUtils.deleteWhiteSpaces((String)obj.getSObject('Supplier__r').get('ControlKey__c'));
            
            //fixed value 
            newDL.vendorNo = mapFixedValues.get('defaultOneTimeVendorId');
        }else{

            /************************************************* K1 Case ******************************************/
            newDL.dataGroupIndicator = 'K1';//for all records sauf "passager"
            String methodPayment = (String)obj.get('PaymentMethod__c');
            if(methodPayment == EM012_Invoice.VIRMENT_PAYMENTMETHOD){
                newDL.partnerBank = '1' ;
            }else{
                newDL.partnerBank = null;
            }
            newDL.vendorNo = (String)obj.getSObject('Supplier__r').get('SupplierNumber__c');//??
        }

        //common mapping between K1 and K2
        newDL.item = String.valueOf(itemNum);
        newDL.itemText = (String)obj.get('Comment__c');//??
        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2 and empty for other grps
        newDL.referenceKey1 = null; //salesforceInvoice name or id ??
        newDL.paymentMethod = (String)obj.get('PaymentMethod__c');//List of values in SAP (wait for validation)??
        //newDL.paymentBlockKey //List of values in SAP (wait for validation)??
        
        Decimal montantTTC = 0;
        if(obj.getsObjectType() == Invoice__c.sObjectType){

            Invoice__c inv = (Invoice__c) obj;
            for( InvoiceLine__c invLine : inv.InvoiceLines__r ){
                Decimal htAmount = 0;
                Decimal tvaAmount = 0;
                if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
                    htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
                    htAmount = setFloorScale(htAmount);
                    if(invLine.TVACode__c != null){
                        tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                        tvaAmount = setFloorScale(tvaAmount);
                    }
                }
                montantTTC += ( htAmount + tvaAmount ) ;   
            }

        }else{//le cas de paiement technique
            Decimal htAmount = setFloorScale( (Decimal)obj.get('HTAmount__c') );
            Decimal tvaAmount = 0 ;
            if( obj.get('TVACode__c') != null ){
                tvaAmount = (htAmount * (Decimal)obj.getSObject('TVACode__r').get('VAT__c') )/100;
                tvaAmount = setFloorScale(tvaAmount);
            } 
            montantTTC = htAmount + tvaAmount;
        }

        //le cas d'avoir le ttc positif
        if(obj.getsObjectType() == Invoice__c.sObjectType && ((String)obj.get('RecordTypeId')) == RT_AvoirInvoice ){
            newDL.transactionCurrencyAmount = String.valueOf(setFloorScale(montantTTC)) ;
        }else{//les autres factures et paiemntTech negatif
            newDL.transactionCurrencyAmount = '-' + String.valueOf(setFloorScale(montantTTC)) ;//ttc??
        }
        //newDL.companyCurrencyAmount = ;//??
        newDL.termsOfPaymentKey = (String)obj.get('PaymentCondition__c');

        return setNullValueToRestOfDLs(newDL);        
    }

    @TestVisible
    private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLs(Integer itemNum, Invoice__c inv, InvoiceLine__c invLine){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        Decimal htAmount = 0;
        Decimal tvaAmount = 0;
        if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
            htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
            htAmount = setFloorScale(htAmount);
            if(invLine.TVACode__c != null){
                tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                tvaAmount = setFloorScale(tvaAmount);
            }
        }
        Decimal montantTTC = ( htAmount + tvaAmount ) ;
        
        if(inv.RecordTypeId == RT_Avance){
            newDL.dataGroupIndicator = 'S';
            if( inv.Entity__r.EntityCode__c != null ){
                String entiteCode = inv.Entity__r.EntityCode__c;
                newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode);
                if(newDL.costCenter == null){
                    //Si il y a des pays (ou bien des entités) qui n'ont pas un centre de cout par default ,du cout on va prendre le centre de cout saisi dans la ligne 
                    newDL.costCenter = invLine.CostCenter__r.CostCenterCode__c; 
                }
            }
            //Compte comptable par défaut utilisé par pays pour les lignes avance
            if(inv.Country__c != null){
                String countryCode = inv.Country__c;
                newDL.glAccount = mapFixedValues.get('defaultGlAccountAvance_'+countryCode);
                if(newDL.glAccount == null){
                    newDL.glAccount = invLine.PurchaseFamilyCode__r.GeneralLedger__c;
                }
            }
        }else{
            if(invLine.AssetCode__c != null){
                newDL.dataGroupIndicator = 'A';
                newDL.assetNumber = invLine.AssetCode__r.immoCode__c;
                newDL.assetSubnumber = mapFixedValues.get('assetSubnumber');//0000
                //review : ???? par pays???
                newDL.glAccount = mapFixedValues.get('defaultGlAccount');//Compte comptable par défaut utilisé dans les lignes de type "A"
            }else {
                newDL.dataGroupIndicator = 'S';
                newDL.costCenter = invLine.CostCenter__r.CostCenterCode__c;
                newDL.glAccount = invLine.PurchaseFamilyCode__r.GeneralLedger__c;//Compte comptable dans Code famille achat       
            }
        }

        //common mapping between A and S
        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);
        if( inv.Contract__c != null && invLine.Type__c != null && invLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_AVANCE){
            String numContrat = inv.Contract__r.Name;//changer la desc pour la ligne de type avance dans une facture base contrat
            newDL.itemText = 'Avance à deduire (pour le contrat : '+numContrat+' )';
        }else{
            newDL.itemText = invLine.FullDescription__c;
        }

        newDL.vatCode = invLine.TVACode__r.VATCodeNumber__c;
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-' +referenceNum; //salesforceInvoice name or id ??


        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            if(htAmount != 0){
                newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(htAmount);//ht
            }else{newDL.taxBaseAmountInDocumentCurrency = '0';}

            if(tvaAmount != 0){
                newDL.taxAmountInDocumentCurrency = '-' + String.valueOf(tvaAmount);//montant tva
            }else{newDL.taxAmountInDocumentCurrency = '0';}

            if(montantTTC != 0){
                newDL.transactionCurrencyAmount = '-' + String.valueOf(montantTTC) ;//ttc
            }else{newDL.transactionCurrencyAmount = '0';}

        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency =String.valueOf(htAmount);//ht
            newDL.taxAmountInDocumentCurrency = String.valueOf(tvaAmount);//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantTTC) ;//ttc
        }

        //toCheck
        /* if(invLine.TVACode__r.Reclaimable__c == true){
            if(inv.RecordTypeId == RT_AvoirInvoice && invLine.HTAmount__c > 0 ){//le cas d'avoir
                newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(invLine.HTAmount__c);//ht
            }else{//les autre types de facture
                newDL.taxBaseAmountInDocumentCurrency =String.valueOf(invLine.HTAmount__c);//ht
            }
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = newDL.taxBaseAmountInDocumentCurrency ;//ttc = ht
        }else{
            //le cas d'avoir
            if(inv.RecordTypeId == RT_AvoirInvoice ){
                if(invLine.HTAmount__c != 0){
                    newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(invLine.HTAmount__c);//ht
                }else{newDL.taxBaseAmountInDocumentCurrency = '0';}
    
                if(invLine.VATAmount__c != 0){
                    newDL.taxAmountInDocumentCurrency = '-' + String.valueOf(invLine.VATAmount__c);//montant tva
                }else{newDL.taxAmountInDocumentCurrency = '0';}
    
                if(invLine.TTCAmount__c != 0){
                    newDL.transactionCurrencyAmount = '-' + String.valueOf(invLine.TTCAmount__c) ;//ttc
                }else{newDL.transactionCurrencyAmount = '0';}
    
            }else{//les autre types de facture
                newDL.taxBaseAmountInDocumentCurrency =String.valueOf(invLine.HTAmount__c);//ht
                newDL.taxAmountInDocumentCurrency = String.valueOf(invLine.VATAmount__c);//montant tva
                newDL.transactionCurrencyAmount = String.valueOf(invLine.TTCAmount__c) ;//ttc
            }
        } */

        
        return setNullValueToRestOfDLs(newDL);        
    }

    /* @TestVisible
    private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLCaseT(Integer itemNum, Invoice__c inv, InvoiceLine__c invLine){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        Decimal montantTVA = invLine.VATAmount__c;

        if(invLine.TVACode__r.AutoLiquidation__c == true){
            montantTVA *= -1 ;
        }

        newDL.item = String.valueOf(itemNum);
        newDL.dataGroupIndicator = 'T';
        newDL.glAccount = invLine.TVACode__r.GLAccount__c;//Compte comptable dans Code TVA

        //toCheck
        newDL.taxBaseAmountInDocumentCurrency = '0';//ht
        
        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){

            if(montantTVA > 0){
                newDL.taxAmountInDocumentCurrency = '-' + String.valueOf(montantTVA);//montant tva
            }else{newDL.taxAmountInDocumentCurrency = String.valueOf(montantTVA);}

        }else{//les autre types de facture
            newDL.taxAmountInDocumentCurrency = String.valueOf(montantTVA);//montant tva
        }

        newDL.transactionCurrencyAmount = newDL.taxAmountInDocumentCurrency ;//ttc = montant tva

        return setNullValueToRestOfDLs(newDL);        
    } */

     //CH03
     @TestVisible
     private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLsCaisse_Cima(Integer itemNum, Invoice__c inv, InvoiceLine__c invLine){
         WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
         Decimal htAmount = 0;
         Decimal tvaAmount = 0;
         if(invLine.UnitPriceHT__c != null && invLine.Quantity__c != null){
             htAmount = invLine.UnitPriceHT__c * invLine.Quantity__c;
             htAmount = setFloorScale(htAmount);
             if(invLine.TVACode__c != null){
                 tvaAmount = (htAmount * invLine.TVACode__r.VAT__c ) / 100 ;
                 tvaAmount = setFloorScale(tvaAmount);
             }
         }
         Decimal montantTTC = ( htAmount + tvaAmount ) ;
 
         if(invLine.AssetCode__c != null){
             newDL.dataGroupIndicator = 'A';
             newDL.assetNumber = invLine.AssetCode__r.immoCode__c;
             newDL.assetSubnumber = mapFixedValues.get('assetSubnumber');//0000
             newDL.glAccount = mapFixedValues.get('defaultGlAccount');//Compte comptable par défaut utilisé dans les lignes de type "A"
         }
         else {
             newDL.dataGroupIndicator = 'S';
             newDL.costCenter = invLine.CostCenter__r.CostCenterCode__c;
              //Compte caisse par défaut utilisé par pays pour les factures caisse
             if(inv.Country__c != null){
                 String countryCode = inv.Country__c;
                 newDL.glAccount = mapFixedValues.get('defaultGlAccountCaisse_'+countryCode);
                 if(newDL.glAccount == null){
                     newDL.glAccount = invLine.PurchaseFamilyCode__r.GeneralLedger__c;
                 }
             }        
         }
         
         newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
         newDL.item = String.valueOf(itemNum);
 
         newDL.vatCode = invLine.TVACode__r.VATCodeNumber__c;
         String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
         //newDL.referenceKey1 = inv.Name + '-' +referenceNum; //salesforceInvoice name or id ?
         newDL.referenceKey1 = inv.Name + '-CSS-' +referenceNum; //salesforceInvoice name or id ?
 
         newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(htAmount);//ht
         newDL.taxAmountInDocumentCurrency = String.valueOf(tvaAmount);//montant tva
         newDL.transactionCurrencyAmount = '-' + String.valueOf(montantTTC) ;//ttc
 
         return setNullValueToRestOfDLs(newDL);      
     }
     //CH03

    @TestVisible
    private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLCaseOfWT(Integer itemNum, List<WR005_ResponseU3Wrapper.DL_Wrapper> listDL , SupplierEntity__c suppEnt){
        
        Decimal montantHT = 0;
        for(WR005_ResponseU3Wrapper.DL_Wrapper dl : listDL ){//tqt pas! on parcours meme le dl de type k1/k2 car montantHt est tjrs null dans ce cas
            if( dl.taxBaseAmountInDocumentCurrency != null ){
                montantHT += math.abs(Decimal.valueOf(dl.taxBaseAmountInDocumentCurrency));
            }
        }

        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(null);
        newDL.dataGroupIndicator = 'WT';
        newDL.item = String.valueOf(itemNum);
        newDL.indicatorForWithholdingTaxType = suppEnt.WHTType__c ;
        newDL.withholdingTaxCode = suppEnt.WHTCode__c;
        newDL.withholdingTaxBaseAmount = String.valueOf(montantHT) ;
        newDL.withholdingTaxAmount = '0';
        
        return setNullValueToRestOfDLs(newDL);        
    }

    //#CH01 : Start
    @TestVisible
    private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLTypeS_RAS(Integer itemNum, Invoice__c inv, Decimal montantRas){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDL.dataGroupIndicator = 'S';
        if( inv.Entity__r.EntityCode__c != null ){
            String entiteCode = inv.Entity__r.EntityCode__c;
            newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode); 
        }
        newDL.glAccount = mapFixedValues.get('defaultGlAccountRAS_MA');

        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);

        newDL.vatCode = 'V0';
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-RAS-' +referenceNum; //salesforceInvoice name or id ??
        
        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            newDL.taxBaseAmountInDocumentCurrency = String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantRas) ;//ttc
        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = '-' + String.valueOf(montantRas) ;//ttc
        }
 
        return setNullValueToRestOfDLs(newDL);        
    }
    //#CH01 : End
    
    //#CH02 : Start
    @TestVisible
    private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLTypeS_RAS_loif(Integer itemNum, Invoice__c inv, Decimal montantRas){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDL.dataGroupIndicator = 'S';
        if( inv.Entity__r.EntityCode__c != null ){
            String entiteCode = inv.Entity__r.EntityCode__c;
            newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode); 
        }
        newDL.glAccount = mapFixedValues.get('defaultGlAccountRAS_MA_Loif');

        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);

        newDL.vatCode = 'V0';
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-TVA-' +referenceNum; //salesforceInvoice name or id ??
        
        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            newDL.taxBaseAmountInDocumentCurrency = String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantRas) ;//ttc
        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = '-' + String.valueOf(montantRas) ;//ttc
        }

        return setNullValueToRestOfDLs(newDL);        
    }
    //#CH02 : End
        //CH03: Start
    //RAS CIMA
    @TestVisible
    private static WR005_ResponseU3Wrapper.DL_Wrapper getMappingDLTypeS_RAS_CIMA(Integer itemNum, Invoice__c inv, Decimal montantRas){
        WR005_ResponseU3Wrapper.DL_Wrapper newDL =new WR005_ResponseU3Wrapper.DL_Wrapper(mapFixedValues.get('dataFlwo'));
        newDL.dataGroupIndicator = 'S';
        if( inv.Entity__r.EntityCode__c != null ){
            String entiteCode = inv.Entity__r.EntityCode__c;
            newDL.costCenter = mapFixedValues.get('defaultCostCenter_'+entiteCode); 
        }
        String Country = inv.Supplier__r.Country__c;
        //Code de la retenue à la source
        String What = inv.Supplier__r.WHTCode__c;
        
        newDL.glAccount = mapRASFixedValues.get(What).code_comptable__c;


        newDL.transactionType = mapFixedValues.get('transactionType'); //Fixed Value : « F15 » for S,K1,K2,"A" and empty for other grps 
        newDL.item = String.valueOf(itemNum);

        newDL.vatCode = 'V0';
        String referenceNum = String.valueOf(itemNum-1).leftPad(3, '0');
        newDL.referenceKey1 = inv.Name + '-TVA-' +referenceNum; //salesforceInvoice name or id ??
        
        //le cas d'avoir
        if(inv.RecordTypeId == RT_AvoirInvoice ){
            newDL.taxBaseAmountInDocumentCurrency = String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = String.valueOf(montantRas) ;//ttc
        }else{//les autre types de facture
            newDL.taxBaseAmountInDocumentCurrency = '-' + String.valueOf(montantRas);//ht
            newDL.taxAmountInDocumentCurrency = '0';//montant tva
            newDL.transactionCurrencyAmount = '-' + String.valueOf(montantRas) ;//ttc
        }

        return setNullValueToRestOfDLs(newDL);        
    }
    //#CH03 : End

    private static WR005_ResponseU3Wrapper.DL_Wrapper setNullValueToRestOfDLs (WR005_ResponseU3Wrapper.DL_Wrapper newDL){
        newDL.internalOrder = null;
        newDL.businessArea = null;
        newDL.profitCenter = null;
        newDL.segment = null;
        newDL.assignment = null;
        newDL.referenceKey2 = null;
        newDL.referenceKey3 = null;
        newDL.baselineDateForDueDateCalculation = null;
        newDL.paymentBlockKey = null;
        newDL.bankCreditPartner = null;
        newDL.vendorName3 = null;
        newDL.vendorName4 = null;
        newDL.vendorPoBox = null;
        newDL.companyCurrencyAmount = null;
        return newDL;
    }

    @TestVisible
    private static List<WR005_ResponseU3Wrapper.DL_Wrapper> cloneDLs(List<WR005_ResponseU3Wrapper.DL_Wrapper> dlsToClone){
        if( dlsToClone != null && dlsToClone.size()>0 ){
            List<WR005_ResponseU3Wrapper.DL_Wrapper> clonedDls = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();
            for( WR005_ResponseU3Wrapper.DL_Wrapper dlToClone : dlsToClone ){
                WR005_ResponseU3Wrapper.DL_Wrapper newDl = new WR005_ResponseU3Wrapper.DL_Wrapper(null);
                newDl.recordTypeIndicator = dlToClone.recordTypeIndicator;
                newDl.item = dlToClone.item;
                newDl.dataGroupIndicator = dlToClone.dataGroupIndicator;
                newDl.glAccount = dlToClone.glAccount;
                newDl.itemText = dlToClone.itemText;
                newDl.costCenter = dlToClone.costCenter;
                newDl.internalOrder = dlToClone.internalOrder;
                newDl.businessArea = dlToClone.businessArea;
                newDl.profitCenter = dlToClone.profitCenter;
                newDl.segment = dlToClone.segment;
                newDl.assignment = dlToClone.assignment;
                newDl.vatCode = dlToClone.vatCode;
                newDl.transactionType = dlToClone.transactionType;
                newDl.referenceKey1 = dlToClone.referenceKey1;
                newDl.referenceKey2 = dlToClone.referenceKey2;
                newDl.referenceKey3 = dlToClone.referenceKey3;
                newDl.assetNumber = dlToClone.assetNumber;
                newDl.assetSubnumber = dlToClone.assetSubnumber;
                newDl.vendorNo = dlToClone.vendorNo;
                newDl.baselineDateForDueDateCalculation = dlToClone.baselineDateForDueDateCalculation;
                newDl.termsOfPaymentKey = dlToClone.termsOfPaymentKey;
                newDl.paymentMethod = dlToClone.paymentMethod;
                newDl.paymentBlockKey = dlToClone.paymentBlockKey;
                newDl.bankCreditPartner = dlToClone.bankCreditPartner;
                newDl.partnerBank = dlToClone.partnerBank;
                newDl.vendorTitle = dlToClone.vendorTitle;
                newDl.vendorName1 = dlToClone.vendorName1;
                newDl.vendorName2 = dlToClone.vendorName2;
                newDl.vendorName3 = dlToClone.vendorName3;
                newDl.vendorName4 = dlToClone.vendorName4;
                newDl.vendorStreet = dlToClone.vendorStreet;
                newDl.vendorCity = dlToClone.vendorCity;
                newDl.vendorPoBox = dlToClone.vendorPoBox;
                newDl.vendorPostalCode = dlToClone.vendorPostalCode;
                newDl.vendorCountry = dlToClone.vendorCountry;
                newDl.vendorRegion = dlToClone.vendorRegion;
                newDl.vendorTaxNumber1 = dlToClone.vendorTaxNumber1;
                newDl.vendorTaxNumber2 = dlToClone.vendorTaxNumber2;
                newDl.vendorIban = dlToClone.vendorIban;
                newDl.vendorBankAccount = dlToClone.vendorBankAccount;
                newDl.vendorBankKey = dlToClone.vendorBankKey;
                newDl.vendorBankCountryKey = dlToClone.vendorBankCountryKey;
                newDl.vendorBankControlKey = dlToClone.vendorBankControlKey;
                newDl.vendorVATRegNumber = dlToClone.vendorVATRegNumber;
                newDl.indicatorForWithholdingTaxType = dlToClone.indicatorForWithholdingTaxType;
                newDl.withholdingTaxCode = dlToClone.withholdingTaxCode;
                newDl.withholdingTaxBaseAmount = dlToClone.withholdingTaxBaseAmount;
                newDl.withholdingTaxAmount = dlToClone.withholdingTaxAmount;
                newDl.taxBaseAmountInDocumentCurrency = dlToClone.taxBaseAmountInDocumentCurrency;
                newDl.taxAmountInDocumentCurrency = dlToClone.taxAmountInDocumentCurrency;
                newDl.transactionCurrencyAmount = dlToClone.transactionCurrencyAmount;
                newDl.companyCurrencyAmount = dlToClone.companyCurrencyAmount;
                newDl.dataFlwo = dlToClone.dataFlwo;
                
                clonedDls.add(newDl);
            }
            if(clonedDls.size()>0){
                return clonedDls;
            }
        }
            
        return null;
    }

    @TestVisible
    private static Decimal setFloorScale(Decimal toround){
        if(toround != null){
            return toround.setScale(DEFAULT_DECIMAL_PLACES,System.RoundingMode.FLOOR);
        }else{
            return null;
        }
    }
    
    //update les factures et paiementTechs envoyer a SAP (le field TECH_StatusSentToSAP__c='Envoyer à SAP')
    @TestVisible
    private static void updateElementsSendedToSAP(List<SObject> recordsToUpdate) {
        if(recordsToUpdate != null && recordsToUpdate.size() > 0 ){
            for(SObject obj : recordsToUpdate){
                String namePost = (String)obj.get('Name');
                if( obj.get('TECH_RefKeySap__c') != null ){
                    String oldRefKey = (String)obj.get('TECH_RefKeySap__c');
                    String subsNumber = oldRefKey.remove(namePost);
                    if(subsNumber == ''){
                        namePost += '-1';
                    }else{
                        Integer index = Integer.valueof(subsNumber.remove('-'));
                        index++;
                        namePost += '-'+ index;
                    }
                }

                obj.put('TECH_RefKeySap__c',namePost);
                obj.put('TECH_StatusSentToSAP__c',EM012_Invoice.STATUS_SAP_SENDED);
                obj.put('TECH_SapSentDate__c',System.today());
                obj.put('TECH_TaggedRecordToSend__c',false);
            }
    
            ObjectUtils.updateByPassingValidation(recordsToUpdate);
        }
    }

    //update les factures et paiementTechs  (le field TECH_TaggedRecordToSend__c='true')
    @TestVisible
    private static void updateTaggedElementsToSend(List<SObject> recordsToUpdate) {
        if(recordsToUpdate != null && recordsToUpdate.size() > 0 ){
            for(SObject obj : recordsToUpdate){
                obj.put('TECH_TaggedRecordToSend__c',true);
            }
    
            ObjectUtils.updateByPassingValidation(recordsToUpdate);
        }
    }
}