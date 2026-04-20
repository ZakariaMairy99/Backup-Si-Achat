/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 10-15-2024
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@RestResource(urlMapping='/testComptable/*')
global without sharing class Reda_U3 {
    private final static Integer DEFAULT_DECIMAL_PLACES = 2;
    private final static String RT_PASSENGER_SUPPLIER = EM001_Account.RT_PassengerSupplier;
    private final static String RT_AVOIR_INVOICE = EM012_Invoice.RT_Avoir;
    private final static String RT_AVANCE = EM012_Invoice.RT_Avance;
    private final static String RT_CONTRACT_BASE_INVOICE = EM012_Invoice.RT_ContractBaseInvoice;
    private final static String RT_BASIC_INVOICE_ORDER_FORM = EM012_Invoice.RT_BasicInvoiceOrderForm;
    private final static Map<String,String> MAP_FIXED_VALUES = EM040_InterfaceParameterMdt.getMapByInterfaceName(new Set<String>{'U3'});
    private final static List<String> PAYS_CIMA = new List<String>{'CI', 'CM', 'GA','SN'};
    //#CH03: Start
    private final static Map<String,Interface_U3_RAS__mdt> MAP_RAS_FIXED_VALUES = EM044_InterfaceU3RASmdt.getMapByInterfaceName(new Set<String>{'U3'});
    //#CH03: End
    //#CH01 : Start
    private final static Decimal AUTO_ENTREPRENEUR_MONTANT_CA = Decimal.valueOf(System.Label.AutoEntrepreneurMontantCA);
    //#CH01 : End

    @HttpPost
    global static WR005_ResponseU3Wrapper getFiltredInvoices(){
        System.debug('***************************************============ Start Webservice U3 ============***************************************');
        WR004_RequestU3Wrapper requestRecord = (WR004_RequestU3Wrapper) JSON.deserialize(RestContext.request.requestBody.toString(), WR004_RequestU3Wrapper.class);

        // recordsToUpdate and recordsToBeTagged are used to store the records that will be updated and tagged
        List<SObject> recordsToUpdate = new List<SObject>();
        List<SObject> recordsToBeTagged = new List<SObject>();
    
        // check if the request is valid sinon return the errors
        List<WR005_ResponseU3Wrapper.Error> errors = GetInvoiceU3Rest_newUtility.checkRequest(requestRecord);
        if(errors.size() > 0){
            return new WR005_ResponseU3Wrapper(errors);
        }

        // create the response object
        WR005_ResponseU3Wrapper resp = new WR005_ResponseU3Wrapper();

        // Set FH Fixed Values
        resp.FH.feederCode = MAP_FIXED_VALUES.get('feederCode');//SF
        resp.FH.feederCountryCode = MAP_FIXED_VALUES.get('feederCountryCode');//MA
        resp.FH.copernicInterfaceNumber = MAP_FIXED_VALUES.get('copernicInterfaceNumber');//MA3

        // Initialize the total amount of lines, credit sign and debit sign
        Integer countOfTotalRecords = 1 ;
        Decimal totalAmountOfLines = 0 ;
        Decimal totalAmountForCreditSign = 0 ;
        Decimal totalAmountForDebitSign = 0 ;

        // Initialize the list of document headers
        List<WR005_ResponseU3Wrapper.DH_Wrapper> listDH = new List<WR005_ResponseU3Wrapper.DH_Wrapper>();


        // i skipped the technical payement part because it's not relevant to the current context

        System.debug('***************************************============ Debut du traitement des factures ============***************************************');

        // decalaration des map invoice, invoice line pour gerer des cas (RAS, AVOIR, AVANCE, ???)
        // 1er  cas : mapRGLinesPerInvoice : Si une ligne de facture est de type retenu de garantie : invLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_RG
        // 2eme cas 'CH01' : mapPhysiqueRASLinesPerInvoice : (Assujettie a la RAS 2023 ! ) : (yearInvoice >= 2023 && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c == 'Physique' && (inv.Supplier__r.RegimeFiscal__c == 'RNS' || inv.Supplier__r.RegimeFiscal__c == 'RNR') ) && (invLine.PurchaseFamilyCode__r.AssujettieRAS__c == true )
        // 3eme cas 'CH01' : mapAutoEntrepreneurRASLinesPerInvoice : le cas de fournisseur Auto-entrepreneur Assujettie à la RAS : yearInvoice >= 2023 && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c == 'Auto-entrepreneur' && inv.Tech_CurrentCAInStatusValide__c > AUTO_ENTREPRENEUR_MONTANT_CA
        // 4eme cas 'CH02' : mapFournisseurBT_PSRASLinesPerInvoice :  le cas ou les lignes de facture sont de nature prestation de service ou bien travaux pour les personne marociane physique : inv.InvoiceDate__c  > Date.newInstance(2024, 7 , 1) && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c =='Physique'  && (invLine.NatureDePrestation__c == 'Bien & travaux' || invLine.NatureDePrestation__c == 'Prestation de service')
        // 5eme cas 'CH03' : mapCimaCaisseLinesPerInvoice : le cas ou le fournisseur est de type CIMA et la facture est caisse : inv.RecordTypeId==EM012_Invoice.RT_Caisse && inv.Supplier__r.isFournisseurCaisse__c==true && PAYS_CIMA.contains(inv.Supplier__r.Country__c)
        // 6eme cas 'CH03' : mapCimaRASPerInvoice : La RAS pour les pays CIMA  : PAYS_CIMA.contains(inv.Supplier__r.Country__c) && inv.Supplier__r.WHTCode__c!=null

        // declaration des map invoice ,  dh pour gerer les avance ? créer un opposite de dh ? : inv.RecordTypeId == RTAVANCE

        // get the list of invoices
        List<Invoice__c> lstInvoices = EM012_Invoice.getListWithLinesByFilters(GetInvoiceU3Rest_newUtility.getSoqlFilter(requestRecord,'Invoice__c'));
        Set<Id> accIds = new Set<Id>();

        // get the id of the suppliers from the invoices list
        for(Invoice__c inv : lstInvoices){
            if(inv.Supplier__c != null){
                accIds.add(inv.Supplier__c);
            }
        }

        // get the map for evry supplier with the list of supplier entity
        Map<Id,List<SupplierEntity__c>> mapListSuppEntBySuppId = EM038_SupplierEntity.getMapListSuppEntByAccIds(accIds);

        // treat the invoices
        for(Invoice__c inv : lstInvoices){
            // Condition pour traiter les factures 
            // 1er  cas : Fournisseur de la facture de type passager et non bloqué pour l'envoi vers SAP
            // 2eme cas : Fournisseur envoyer a SAP et non bloqué pour l'envoi vers SAP et la date d'envoi vers SAP est différente de la date d'aujourd'hui
            // 3eme cas : Fournisseur de type caisse et non bloqué pour l'envoi vers SAP // ajouter par yahya !! 
            if( ( inv.Supplier__r.RecordTypeId == RT_PASSENGER_SUPPLIER && inv.Supplier__r.BlockSendToSAP__c == false ) || ( inv.Supplier__r.TECH_SendedToSap__c == true && inv.Supplier__r.BlockSendToSAP__c == false && inv.Supplier__r.TECH_SapSentDateSupplier__c != null && inv.Supplier__r.TECH_SapSentDateSupplier__c != Date.Today() ) || ( inv.Supplier__r.IsFournisseurCaisse__c == true && inv.Supplier__r.BlockSendToSAP__c == false  )){
                Integer yearInvoice ;
                if(inv.InvoiceDate__c != null){
                    yearInvoice = inv.InvoiceDate__c.year();
                }
                // list of dls to be added to the 
                List<WR005_ResponseU3Wrapper.DL_Wrapper> listDL = new List<WR005_ResponseU3Wrapper.DL_Wrapper>();

                // créer un DH pour chaque facture
                WR005_ResponseU3Wrapper.DH_Wrapper newDH = GetInvoiceU3Rest_newUtility.getMappingDH(inv);

                Integer itemNum = 1; // itemNum est un compteur pour les factures

                // 2-- remplir DL header (K1 Ou K2) :
                WR005_ResponseU3Wrapper.DL_Wrapper newDLHeader = GetInvoiceU3Rest_newUtility.getMappingDLHeader(itemNum,inv);

                //  Cas a ne pas payer
                // Soit la facture est de type contrat et le montant restant de l'avance a deduire est superieur a 0 ou le montant de l'avance est superieur a 0
                // Soit la facture est de type bon de commande et le montant de l'avance autorisé est superieur a 0
                if((inv.RecordTypeId == RT_CONTRACT_BASE_INVOICE && inv.Contract__c != null && ( (inv.Contract__r.RemainingAdvanceAmountToBeDeducted__c > 0 ) || (inv.AvanceTotalAmount__c != null && inv.AvanceTotalAmount__c > 0)) )
                    || (inv.RecordTypeId == RT_BASIC_INVOICE_ORDER_FORM && inv.OrderForm__c != null && inv.OrderForm__r.AdvanceAuthorizedInvoiced__c != null && inv.OrderForm__r.AdvanceAuthorizedInvoiced__c > 0 )){
                    //change methode de paiement == 'a ne pas payer' 
                    newDLHeader.paymentMethod = 'H';//'H':a ne pas payer
                    newDLHeader.partnerBank = null;
                }

                String descText; // to dertimante
                countOfTotalRecords++;
                itemNum++;
                listDL.add(newDLHeader);
                // fin traitement de la premiere ligne dl relative ala facture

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
                    Decimal montantTTC = ( htAmount + tvaAmount ) ;  // a ce stade j'ai les trois montants HT, TVA et TTC

                    if(montantTTC > 0){
                        // Cas de la facture de type avance
                        if(inv.RecordTypeId == RT_AVANCE){
                                //le cas de tva autoliquide
                                if(invLine.TVACode__r.AutoLiquidation__c == true && tvaAmount > 0){
                                    //reduire le montantTVA From le ttc de headerLIne(K1OrK2)
                                    Decimal ttcHeader = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                                    ttcHeader -= tvaAmount;
                                    listDL.get(0).transactionCurrencyAmount = '-' + String.valueOf(ttcHeader) ; // pourquo ic devenu -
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

                                if(descText == null){
                                    descText = invLine.FullDescription__c;
                                }
                        }
                        //tester si une ligne de type retenu de garantie : invLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_RG
                        else if(invLine.Type__c != null && invLine.Type__c == EM016_InvoiceLine.INVOICE_LINE_TYPE_RG ){
                                //remplir la map : mapRGLinesPerInvoice
                                //change le DLHeader ttc :
                                Decimal ttcAmmount = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                                ttcAmmount -= montantTTC;
                                //le cas d'avoir le ttc positif
                                if( inv.RecordTypeId == RT_AVOIR_INVOICE ){
                                    listDL.get(0).transactionCurrencyAmount = String.valueOf(ttcAmmount) ;
                                }else{
                                    listDL.get(0).transactionCurrencyAmount = '-' + String.valueOf(ttcAmmount) ;//ttc??
                                }
                        } 
                        else{
                            //le cas de tva autoliquide
                            if(invLine.TVACode__r.AutoLiquidation__c == true && tvaAmount > 0){
                                //reduire le montantTVA From le ttc de headerLIne(K1OrK2)
                                Decimal ttcHeader = math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                                ttcHeader -= tvaAmount;
                                //le cas d'avoir le ttc positif
                                if( inv.RecordTypeId == RT_AVOIR_INVOICE ){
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
                            if(descText == null){
                                descText = invLine.FullDescription__c;
                            }
            
                            //add this after le changement de creation d'une facture pour la RAS et une facture pour le loyer
                            if(invLine.ContractLine__c != null && invLine.ContractLine__r.TECH_IsGeneratedForRAS__c == true){
                                //remplir default vendorId for RAS
                                if(inv.Country__c != null){
                                    String countryCode = inv.Country__c;
                                    listDL.get(0).vendorNo = MAP_FIXED_VALUES.get('defaultVendorIdForRAS_'+countryCode);
                                }
                                listDL.get(0).paymentMethod = 'H'; //change methode de paiement =='a ne pas payer'
                                listDL.get(0).partnerBank = null;
                                listDL.get(0).itemText = invLine.FullDescription__c;
                            }    
                        }
                        // les traitements specifiques !! 
                        if( yearInvoice >= 2023 && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c == 'Physique' && (inv.Supplier__r.RegimeFiscal__c == 'RNS' || inv.Supplier__r.RegimeFiscal__c == 'RNR') ){
                            if(invLine.PurchaseFamilyCode__r.AssujettieRAS__c == true ){
                                // remplir la map : mapPhysiqueRASLinesPerInvoice
                                System.debug(' nedd to fill the mapPhysiqueRASLinesPerInvoice');
                            }
                        }
                        else if( yearInvoice >= 2023 && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c == 'Auto-entrepreneur' &&
                                    inv.Tech_CurrentCAInStatusValide__c > AUTO_ENTREPRENEUR_MONTANT_CA){
                            // remplir la map : mapAutoEntrepreneurRASLinesPerInvoice
                            System.debug(' nedd to fill the mapAutoEntrepreneurRASLinesPerInvoice');
                        }
                        if(inv.InvoiceDate__c  > Date.newInstance(2024, 7 , 1) && inv.Supplier__r.Country__c == 'MA' && inv.Supplier__r.SupplierTitle__c =='Physique'  && (invLine.NatureDePrestation__c == 'Bien & travaux' || invLine.NatureDePrestation__c == 'Prestation de service')){
                            // remplir la map : mapFournisseurBT_PSRASLinesPerInvoice
                            System.debug(' nedd to fill the mapFournisseurBT_PSRASLinesPerInvoice');                        
                        }
                        if(inv.RecordTypeId==EM012_Invoice.RT_Caisse && inv.Supplier__r.isFournisseurCaisse__c==true && PAYS_CIMA.contains(inv.Supplier__r.Country__c)){
                            // remplir la map : mapCimaCaisseLinesPerInvoice
                            System.debug(' nedd to fill the mapCimaCaisseLinesPerInvoice');
                        }
                        if(PAYS_CIMA.contains(inv.Supplier__r.Country__c) && inv.Supplier__r.WHTCode__c!=null){
                            // remplir la map : mapCimaRASPerInvoice
                            System.debug(' nedd to fill the mapCimaRASPerInvoice');
                        }
                    }
                }

                // 4-- remplir DL de type WT
                // Cas : Faccture avance et sujet a la declaration d'honoraire et l'entite du fournisseur st l'entite de la facture
                if(inv.RecordTypeId != RT_AVANCE && inv.SubjectHonoraryDeclaration__c == true && mapListSuppEntBySuppId.get(inv.Supplier__c) != null ){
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

                // remplir itemText  
                // type de facture avance et facture base contrat ou demande d'achat
                if( inv.RecordTypeId == RT_Avance && (inv.Contract__c != null || inv.OrderForm__c != null) ){
                    if(inv.Contract__c != null){
                        listDL.get(0).itemText = 'Avance pour le contrat ('+inv.Contract__r.Name+' )';
                    }else{
                        listDL.get(0).itemText = 'Avance pour le bon de commande ('+inv.OrderForm__r.Name+' )';
                    }
                }else if(descText != null ){
                    listDL.get(0).itemText = descText;
                }

                // calcul des valeur montant utilise dans le fh (credi debit total)
                totalAmountOfLines += math.abs(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount));
                if(Decimal.valueOf(listDL.get(0).transactionCurrencyAmount) < 0){
                    totalAmountForCreditSign += Decimal.valueOf(listDL.get(0).transactionCurrencyAmount);
                }else{
                    totalAmountForDebitSign += Decimal.valueOf(listDL.get(0).transactionCurrencyAmount);
                }

                // add the list of dls to the dh 
                newDH.DL=listDL;
                listDH.add(newDH);

                //remplir map d'avance pour creer une DH opposite
                if( inv.RecordTypeId == RT_AVANCE ){
                    // remplir la map : mapDHAvancePerInvoice
                    System.debug(' nedd to fill the mapDHAvancePerInvoice');
                }             
                recordsToUpdate.add(inv);
            }
            else{
                recordsToBeTagged.add(inv);
            }
        }

        // Traitement pour les maps des cas specifiques
        // add "retenue de garantie" lines comme des DHs : mapRGLinesPerInvoice
        // add opposite "Avance" DH pour les factures avance : mapDHAvancePerInvoice
        // add "RAS" calcul for physique Supplier (10% à l'etat de total HT) : mapPhysiqueRASLinesPerInvoice
        // add "RAS" calcul for auto-entrepreneur Supplier (30% à l'etat de total HT) : mapAutoEntrepreneurRASLinesPerInvoice
        // add "RAS" calcul for fournisseur Bien & Travaux, Prestataire De Service (Personnes physique) : mapFournisseurBT_PSRASLinesPerInvoice
        // add treatement for CIMA caisse : mapCimaCaisseLinesPerInvoice
        // add treatement for CIMA RAS : mapCimaRASPerInvoice
        System.debug('***************************************============ Fin du traitement des factures ============***************************************');

        // remlire le rest du FH avec les montants calculer 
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