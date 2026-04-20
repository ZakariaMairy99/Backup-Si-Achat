/** 
* @author D&A TECHNOLOGIES
* @date Création  
* @description ApprovalProcessService is a service class for Approval Matrix Custom Metadata type
*/
public without sharing class ApprovalProcessService { 
    
    public static Map<String,List<ApprovalMatrix__mdt>> approvalMatrixMap = new Map<String,List<ApprovalMatrix__mdt>>();
    public static Map<String,Id> approvalNameToIdMap = new Map<String,Id>();
    public static Map<Id,User> idToUserMap = new Map<Id,User>();
    public static Map<String,Set<Id>> groupMembersMap = new Map<String,Set<Id>>();

    
    /**
* @description return initial approval process steps for given sobjectName. 
* @param String : string sobjectName 
* @return : WR001_GetApprovalMatrix
*/ 
    
    public static void setDefaultApprovalProcessSteps(Id recordId){
        String sObjectName = ObjectUtils.getObjectApiNameById(recordId);
        Set<String> costCenterSet =  new Set<String>();
        Set<String> famillyCodeSet =  new Set<String>();
        String query;
        Decimal ttc = null;
        Integer deliveryDays = null;
        String recordTypeName = null;
        String country = null;
        Id approval1 = null;
        Id approval2 = null;
        String approvalName1 = null;
        String approvalName2 = null;
        map<String,Set<String>> mapCostCenterByFamillyCode = new map<String,Set<String>>();
        //*****************************PurchaseOrder__c**********************************
        if(sobjectName.equalsIgnoreCase('PurchaseOrder__c') ){

            // Entete_D_Une_Demande_D_Achat has no lines and no TTC amount — handle separately
            PurchaseOrder__c poForRt = EM002_PurchaseOrder.getRecordByTypeRecordId(recordId);
            if(poForRt != null && poForRt.RecordTypeId == EM002_PurchaseOrder.RT_ENTETE_DEMANDE_ACHAT){
                System.debug('⏩ Entete_D_Une_Demande_D_Achat: ttc=0, skipping lines');
                ttc = 0;
                recordTypeName = EM002_PurchaseOrder.ENTETE_DEMANDE_ACHAT_RECORD_TYPE_DEV_NAME;
                country = 'MA';
            } else if (poForRt != null && poForRt.RecordTypeId == EM002_PurchaseOrder.RT_CONSULTATION_RESTREINTE) {
                System.debug('⏩ Demande_D_achat_avec_consultation_restreinte: ttc=0, skipping lines');
                ttc = 0;
                recordTypeName = EM002_PurchaseOrder.CONSULTATION_RESTREINTE_RECORD_TYPE_DEV_NAME;
                country = 'MA';
            }else {
            List<PurchasingLine__c> purchasingLines = EM004_PurchasingLine.getListPoId(new Set<Id> {recordId});
            
            // -debut            
            List<sObject> poList = ObjectUtils.getRecordById('PurchaseOrder__c', 'convertCurrency(TotalCostTTC__c)', new Set<Id>{recordId});
            if(poList != null && poList.size() > 0){
                ttc = (Decimal) poList.get(0).get('TotalCostTTC__c');
            }
            // -fin

            for(PurchasingLine__c pl : purchasingLines){
                /* if(ttc == null){
                    ttc = pl.PurchaseOrder__r.TotalCostTTC__c;
                } */
                if(recordTypeName == null){
                    recordTypeName = pl.PurchaseOrder__r.RecordType.DeveloperName ;
                }
                if(country == null){
                    country = pl.PurchaseOrder__r.country__c;
                }
                if(pl.PurchaseFamilyCode__r.PurchaseFamilyCode__c != null && mapCostCenterByFamillyCode.get(pl.PurchaseFamilyCode__r.PurchaseFamilyCode__c)!= null){
                    mapCostCenterByFamillyCode.get(pl.PurchaseFamilyCode__r.PurchaseFamilyCode__c).add(pl.CostCenter__r.CostCenterCode__c);
                }else if(pl.PurchaseFamilyCode__r.PurchaseFamilyCode__c != null){
                    mapCostCenterByFamillyCode.put(pl.PurchaseFamilyCode__r.PurchaseFamilyCode__c,new set<String>{pl.CostCenter__r.CostCenterCode__c});
                }
                costCenterSet.add(pl.CostCenter__r.CostCenterCode__c);
            }
            System.debug('cost center set :' + costCenterSet);
            } // end else (non-Entete record types)
        //*****************************Account**********************************
        }else if (sobjectName.equalsIgnoreCase('Account') ){
            List<Account> acc = EM001_Account.getListByIds(new set<id> {recordId});
            recordTypeName =  !acc.isEmpty() ? String.valueOf(acc[0].RecordType.DeveloperName) : null;
            country = !acc.isEmpty() ? String.valueOf(acc[0].Country__c) : null;
     
        //*****************************Reception__c**********************************
        }else if (sobjectName.equalsIgnoreCase('Reception__c') ){
            List<Reception__c> receptions = EM006_Reception.getListByIds(new set<id> {recordId});
            deliveryDays = !receptions.isEmpty() ? Integer.valueOf(receptions[0].DaysReception_BC__c) : null;
            recordTypeName =  !receptions.isEmpty() ? String.valueOf(receptions[0].RecordType.DeveloperName) : null;
            country =  !receptions.isEmpty() ? String.valueOf(receptions[0].country__c) : null;
            // -debut            
            List<sObject> recList = ObjectUtils.getRecordById('Reception__c', 'convertCurrency(AmountTTCReceived__c)', new Set<Id>{recordId});
            if(recList != null && recList.size() > 0){
                ttc = (Decimal) recList.get(0).get('AmountTTCReceived__c');
            }
            //ttc = !receptions.isEmpty() ? receptions[0].AmountTTCReceived__c : null;
            // -fin
                
       
        //*****************************Invoice__c**********************************
        }else if (sobjectName.equalsIgnoreCase('Invoice__c') ){
            List<InvoiceLine__c> invoiceLines = EM016_InvoiceLine.getListByInvoiceIds(new Set<Id> {recordId});
            
            // -debut            
            List<sObject> invList = ObjectUtils.getRecordById('Invoice__c', 'convertCurrency(TotalAmountTTC__c)', new Set<Id>{recordId});
            if(invList != null && invList.size() > 0){
                ttc = (Decimal) invList.get(0).get('TotalAmountTTC__c');
            }
            // -fin

            for(InvoiceLine__c invl : invoiceLines){
                /* if(ttc == null){
                    ttc = invl.Invoice__r.TotalAmountTTC__c;
                } */
                if(recordTypeName == null){
                    recordTypeName =  invl.Invoice__r.RecordType.DeveloperName;
                }
                if(country == null){
                    country =  invl.Invoice__r.country__c;
                }
                if(approval1 == null){
                    approval1 =  invl.Invoice__r.contract__r.Approval1__c;
                    approvalName1 = invl.Invoice__r.contract__r.Approval1__r.Name;
                }
                if(approval2 == null){
                    approval2 =  invl.Invoice__r.contract__r.Approval2__c;
                    approvalName2 = invl.Invoice__r.contract__r.Approval2__r.Name;
                }
                if(invl.PurchaseFamilyCode__r.PurchaseFamilyCode__c != null && mapCostCenterByFamillyCode.get(invl.PurchaseFamilyCode__r.PurchaseFamilyCode__c)!= null){
                    mapCostCenterByFamillyCode.get(invl.PurchaseFamilyCode__r.PurchaseFamilyCode__c).add(invl.CostCenter__r.CostCenterCode__c);
                }else if(invl.PurchaseFamilyCode__r.PurchaseFamilyCode__c != null){
                    mapCostCenterByFamillyCode.put(invl.PurchaseFamilyCode__r.PurchaseFamilyCode__c,new set<String>{invl.CostCenter__r.CostCenterCode__c});
                }
                costCenterSet.add(invl.CostCenter__r.CostCenterCode__c);
            }
          
        //*****************************Contract__c**********************************
        }else if (sobjectName.equalsIgnoreCase('Contract__c') ){
            System.debug(' $$ approvalProcessService');
           List<ContractLine__c> contractLines = EM009_ContractLine.getListByContractIds(new Set<Id> {recordId});
           System.debug(' $$ contractLines bef '+contractLines);

           // -debut            
           List<sObject> contratList = ObjectUtils.getRecordById('Contract__c', 'convertCurrency(TotalAmountOfContract__c)', new Set<Id>{recordId});
           if(contratList != null && contratList.size() > 0){
               ttc = (Decimal) contratList.get(0).get('TotalAmountOfContract__c');
           }
           // -fin

            for(ContractLine__c cl : contractLines){
                /* if(ttc == null){
                    ttc = cl.contract__r.TotalAmountOfContract__c;
                } */
                if(recordTypeName == null){
                    recordTypeName =  cl.RecordType.DeveloperName;
                }
                if(country == null){
                    country =  cl.Contract__r.country__c;
                }

                if(cl.PurchaseFamilyCode__r.PurchaseFamilyCode__c != null && mapCostCenterByFamillyCode.get(cl.PurchaseFamilyCode__r.PurchaseFamilyCode__c)!= null){
                    mapCostCenterByFamillyCode.get(cl.PurchaseFamilyCode__r.PurchaseFamilyCode__c).add(cl.CostCenter__r.CostCenterCode__c);
                }else if(cl.PurchaseFamilyCode__r.PurchaseFamilyCode__c != null){
                    mapCostCenterByFamillyCode.put(cl.PurchaseFamilyCode__r.PurchaseFamilyCode__c,new set<String>{cl.CostCenter__r.CostCenterCode__c});
                }
                costCenterSet.add(cl.CostCenter__r.CostCenterCode__c);

                
            }
        System.debug(' $$ contractLines after '+contractLines);
            
         //*****************************TechnicalPayment__c**********************************
        } else if (sobjectName.equalsIgnoreCase('TechnicalPayment__c') ){
            
            List<TechnicalPayment__c> tp = new list <TechnicalPayment__c> ([select id,RecordType.DeveloperName,Country__c,CostCenter__r.CostCenterCode__c,TotalAmountTTC__c from TechnicalPayment__c where id = :recordId ]);
            recordTypeName =  !tp.isEmpty() ? String.valueOf(tp[0].RecordType.DeveloperName) : null;
            country = !tp.isEmpty() ? String.valueOf(tp[0].Country__c) : null;
            if(tp != null && tp.size() > 0){
                ttc = (Decimal) tp.get(0).get('TotalAmountTTC__c');
            }
			costCenterSet.add(tp[0].CostCenter__r.CostCenterCode__c);
        //*****************************Budget__c**********************************
        }else if (sobjectName.equalsIgnoreCase('Budget__c')) {
        // On récupère tout sur le Header directement
        List<Budget__c> budgets = [SELECT BudgetAmount__c, Entity__r.Pays__c, RecordType.DeveloperName, 
                                        CostCenter__r.CostCenterCode__c, PurchaseFamilyCode__r.PurchaseFamilyCode__c 
                                FROM Budget__c WHERE Id = :recordId];
        if(!budgets.isEmpty()){
            ttc = budgets[0].BudgetAmount__c;
            country = 'MA'; // Ou budgets[0].Entity__r.Pays__c
            recordTypeName = budgets[0].RecordType.DeveloperName;
            
            // On remplit les sets pour la matrice avec les champs du Header
            if(budgets[0].CostCenter__r.CostCenterCode__c != null){
                costCenterSet.add(budgets[0].CostCenter__r.CostCenterCode__c);
            }
            if(budgets[0].PurchaseFamilyCode__r.PurchaseFamilyCode__c != null){
                String fCode = budgets[0].PurchaseFamilyCode__r.PurchaseFamilyCode__c;
                mapCostCenterByFamillyCode.put(fCode, new Set<String>{budgets[0].CostCenter__r.CostCenterCode__c});
            }
        }
        }else if (sobjectName.equalsIgnoreCase('Appel_Offres__c')) {
        // We fetch the amount from the AO and the country from the linked Purchase Order (DA)
        List<Appel_Offres__c> aoList = [SELECT  Montant_Caution_Provisoire__c,
                                            Demande_Achat__r.country__c, 
                                            RecordType.DeveloperName 
                                        FROM Appel_Offres__c WHERE Id = :recordId LIMIT 1];
        if(!aoList.isEmpty()){
            // FIX: If the caution amount is empty, we use 0.0 so the comparison works
            ttc = aoList[0].Montant_Caution_Provisoire__c == null ? 1 : aoList[0].Montant_Caution_Provisoire__c;
            country = aoList[0].Demande_Achat__r.country__c;
            recordTypeName = aoList[0].RecordType.DeveloperName;
        }
        }
          
       
        sObject rec = Database.query('select TECH_ApprovalProcessSteps__c  from ' + sObjectName + ' where id = :recordId limit 1');
		System.debug(' $$ recc '+rec);
        rec.put('TECH_ApprovalProcessSteps__c' , JSON.serialize(getInitialApprovalStepsJson(sObjectName, ttc,costCenterSet,deliveryDays,recordTypeName,country,
                                                                                            mapCostCenterByFamillyCode,approval1,approval2,approvalName1,approvalName2))); 
        System.debug(' $$  rec av'+rec.get('TECH_ApprovalProcessSteps__c'));
        ObjectUtils.updateByPassingValidation(rec);
        System.debug(' $$  rec ap'+rec.get('TECH_ApprovalProcessSteps__c'));

        
    }
    /**
    * @description return initial approval process steps for given sobjectName. 
    * @param String : string sobjectName
    * @return : WR001_GetApprovalMatrix
    */ 
    
    public static WR001_GetApprovalMatrix getInitialApprovalStepsJson(String sObjectName,Decimal ttc, Set<String> costCenterSet, Integer deliveryDays, String recordTypeName,string country,
    map<String,Set<String>> mapCostCenterByFamillyCode,Id approval1,Id approval2,String approvalName1,String approvalName2){
        //String sobjectName,Decimal ttc, Set<String> costCenterSet
        WR001_GetApprovalMatrix approvalMatrix = new WR001_GetApprovalMatrix();
        List<WR001_GetApprovalMatrix.Step> steps = new List<WR001_GetApprovalMatrix.Step>();
        set<String> groupName = new set<String>();
        Integer count = 0 ;
        set<Id> ApprovalId = new set<Id>();
        
        list<ApprovalMatrixParameter__c> listAppMatrix = prepareApprovalMatrix(sObjectName,ttc,costCenterSet,deliveryDays,recordTypeName,country,mapCostCenterByFamillyCode);
        System.debug('sObjectName' + sObjectName);
        System.debug('ttc' + ttc);
        System.debug('costCenterSet' + costCenterSet);
        System.debug('deliveryDays' + deliveryDays);
        System.debug('recordTypeName' + recordTypeName);
        System.debug('country' + country);
        System.debug('mapCostCenterByFamillyCode' + mapCostCenterByFamillyCode);
        for(ApprovalMatrixParameter__c apprMatrix :listAppMatrix){
            if(!objectUtils.IsEmpty(apprMatrix.Group__c)){
                groupName.add(apprMatrix.Group__c);
            }
            if(!objectUtils.IsEmpty(apprMatrix.DelegatedGroup__c)){
                groupName.add(apprMatrix.DelegatedGroup__c);
            }
        }
        list<Group> listGroup = new list<Group>([Select Id, Name,DeveloperName  From Group Where DeveloperName in :groupName]);
        map<String,Group> mapGroupByName= new map<String,Group>();
        for(group grp:listGroup){
            mapGroupByName.put(grp.DeveloperName,grp);
        }
        System.debug(' approval1 '+approval1);
        if(approval1 != null && !ApprovalId.contains(approval1)){
            count++;
            WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();
            step.orderStep = count;
            step.createTask = true;
            step.IsObservator = false;
            step.isUser = true;
            step.ApprovalName = approvalName1; 
            step.ApprovalID = approval1 ;
            steps.add(step);
            ApprovalId.add(approval1);
        }
       System.debug(' approval2 '+approval2);

        if(approval2 != null  && !ApprovalId.contains(approval2)){
            count++;
            WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();
            step.orderStep = count;
            step.createTask = true;
            step.IsObservator = false;
            step.isUser = true;
            step.ApprovalName = approvalName2; 
            step.ApprovalID = approval2 ;
            steps.add(step);      
            ApprovalId.add(approval2);
        }
        for(ApprovalMatrixParameter__c apprMatrix :listAppMatrix){
            count++;
            WR001_GetApprovalMatrix.Step step = new WR001_GetApprovalMatrix.Step();
            step.orderStep = count;
            step.createTask = true;
            step.role = apprMatrix.Role__c;
            step.IsObservator = apprMatrix.IsObservator__c;
            if(apprMatrix.Group__c != null && mapGroupByName.get(apprMatrix.Group__c) != null){
                step.isUser = false;
                step.ApprovalName = apprMatrix.Group__c;
                step.ApprovalID = mapGroupByName.get(apprMatrix.Group__c).Id;
            }
            else if(apprMatrix.Approval__c != null){
                step.isUser = true;
                step.ApprovalName = apprMatrix.Approval__r.Name; 
                step.ApprovalID = apprMatrix.Approval__c ;              
                if(apprMatrix.DelegatedUser__c != null){
                    step.delegatedApprovalName = apprMatrix.DelegatedUser__r.Name; 
                    step.delegatedApprovalId = apprMatrix.DelegatedUser__c ;
                    step.delegatedIsUser = true;
                }else if (apprMatrix.DelegatedGroup__c != null && mapGroupByName.get(apprMatrix.DelegatedGroup__c) != null){
                    step.delegatedApprovalName = apprMatrix.DelegatedGroup__c; 
                    step.delegatedApprovalId =  mapGroupByName.get(apprMatrix.DelegatedGroup__c).Id;
                    step.delegatedIsUser = false;
                }              
            }
            if(!ApprovalId.contains(step.ApprovalID)){
                ApprovalId.add(step.ApprovalID);
                steps.add(step);
            }
        }
        approvalMatrix.steps = steps;
        return approvalMatrix;
    }
    
    public static List<ApprovalMatrixParameter__c> prepareApprovalMatrix(String sobjectName,Decimal ttc, Set<String> costCenterSet, Integer deliveryDays,String recordTypeName,string country,map<String,Set<String>> mapCostCenterByFamillyCodeOld){       
        List<ApprovalMatrixParameter__c> approvalMatrix = new List<ApprovalMatrixParameter__c>(); 
        list<Approval_Matrix_Order__mdt> approvalOrder = new list<Approval_Matrix_Order__mdt>();
        List<ApprovalMatrixParameter__c>  approvalMatrixParams = new List<ApprovalMatrixParameter__c>();
        set<string> approvalWithCodeFSet= new set<string>();

        boolean retry= false;
       
        System.debug('sobjectName : ' + sobjectName);
        System.debug('costCenterSet : ' + costCenterSet);
        
        //String recordTypeName = ObjectUtils.getRecordTypeDevlopperNameById(sobjectName, recordTypeId);
        if(!ObjectUtils.IsEmpty(recordTypeName)){  
            System.debug('hm here testing approv');
            System.debug('recordTypeName '+recordTypeName);
            approvalMatrixParams = EM014_ApprovalMatrixParameter.getListByObjectAndCountryAndRecordType(sobjectName, country, recordTypeName);
            System.debug('approvalMatrixParams '+approvalMatrixParams);
        }

        if(approvalMatrixParams.size() == 0){
            approvalMatrixParams = EM014_ApprovalMatrixParameter.getListByObjectAndCountry(sobjectName, country);
        }
        System.debug('approvalMatrixParamsSecond : ' + approvalMatrixParams);
        if(!ObjectUtils.IsEmpty(recordTypeName)){
            approvalOrder = EM027_ApprovalMatrixOrderMdt.getListByObjectAndRecordType(sobjectName, recordTypeName, country);
        }
        if(approvalOrder.size() == 0 || ObjectUtils.IsEmpty(recordTypeName) ){
            approvalOrder = EM027_ApprovalMatrixOrderMdt.getListByObject(sobjectName,country);
        }
        for(Approval_Matrix_Order__mdt ord :approvalOrder){
            for( ApprovalMatrixParameter__c param: approvalMatrixParams){
                if(param.Role__c == ord.MasterLabel){
                    System.debug('param.Role__c == ord.MasterLabel');
                    if(sobjectName.equalsIgnoreCase(EM002_PurchaseOrder.SOBJECT_API_NAME) || sobjectName.equalsIgnoreCase('Contract__c')
                      || sobjectName.equalsIgnoreCase('Invoice__c') ){
                        if(param.PurchaseFamilyCode__c != null && mapCostCenterByFamillyCodeOld.keySet().contains(param.PurchaseFamilyCode__c)){
                            approvalWithCodeFSet.add(param.PurchaseFamilyCode__c);
                        } 
                    }
                }
            }
        }

        for(Approval_Matrix_Order__mdt ord :approvalOrder){

             Set<String> costCenterSet2 = new Set<String>();
             map<String,Set<String>> mapCostCenterByFamillyCode = new map<String,Set<String>>(mapCostCenterByFamillyCodeOld);
             //mapCostCenterByFamillyCode = mapCostCenterByFamillyCodeOld;
            for( ApprovalMatrixParameter__c param: approvalMatrixParams){
                //System.debug('param : ' + param.Role__c);
                if(param.Role__c == ord.MasterLabel){
                    retry = true;
                    System.debug('param.Role__c == ord.MasterLabel');
                    if(sobjectName.equalsIgnoreCase(EM002_PurchaseOrder.SOBJECT_API_NAME)){
                        if(param.PurchaseFamilyCode__c != null && mapCostCenterByFamillyCode.keySet().contains(param.PurchaseFamilyCode__c)){
                            System.debug(' param.MaxAmount__c '+ param.MaxAmount__c);
                            if(param.MinAmount__c <= ttc){
                                if( param.MaxAmount__c == null ){
                                    System.debug('param.MaxAmount__c == null');
                                    approvalMatrix.add(param);
                                }else if( param.MaxAmount__c >= ttc ){
                                    System.debug('param.MaxAmount__c >= ttc');
                                    approvalMatrix.add(param);
                                }
                            }
                            System.debug(' haD&A TECHNOLOGIESa  mapCostCenterByFamillyCode old :'+ mapCostCenterByFamillyCode);
                            mapCostCenterByFamillyCode.remove(param.PurchaseFamilyCode__c);
                            System.debug('haD&A TECHNOLOGIESa mapCostCenterByFamillyCode new:'+ mapCostCenterByFamillyCode);
                          
                        }
                    }else if (sobjectName.equalsIgnoreCase('Account') ){
                        approvalMatrix.add(param);
                    }else if (sobjectName.equalsIgnoreCase('Reception__c') ){
                        System.debug('param ham: ' + param);
                        if( (param.DelivryThresholdDays__c ==0 || deliveryDays < param.DelivryThresholdDays__c ) && param.MinAmount__c <= ttc  ){
                            //aniss -debut
                            if( param.MaxAmount__c == null ){
                                approvalMatrix.add(param);
                            }else if( param.MaxAmount__c >= ttc ){
                                approvalMatrix.add(param);
                            }
                            //aniss -fin
                        }
                    }else if(sobjectName.equalsIgnoreCase('Invoice__c')){
                        if(param.PurchaseFamilyCode__c != null && mapCostCenterByFamillyCode.keySet().contains(param.PurchaseFamilyCode__c) && param.MinAmount__c <= ttc ){
                            //aniss -debut
                            if( param.MaxAmount__c == null ){
                                approvalMatrix.add(param);
                            }else if( param.MaxAmount__c >= ttc ){
                                approvalMatrix.add(param);
                            }
                            //aniss -fin
                            mapCostCenterByFamillyCode.remove(param.PurchaseFamilyCode__c);
                        }
                    }else if(sobjectName.equalsIgnoreCase('Contract__c')){
                        if(param.PurchaseFamilyCode__c != null && mapCostCenterByFamillyCode.keySet().contains(param.PurchaseFamilyCode__c)){
                            if(param.MinAmount__c <= ttc ){
                                //aniss -debut
                                if( param.MaxAmount__c == null ){
                                    approvalMatrix.add(param);
                                }else if( param.MaxAmount__c >= ttc ){
                                    approvalMatrix.add(param);
                                }
                                //aniss -fin
                            }  
                            mapCostCenterByFamillyCode.remove(param.PurchaseFamilyCode__c);
                        }
                    }else if(sobjectName.equalsIgnoreCase('TechnicalPayment__c') ){
                        if((  (param.CostCenterCode__c != null && costCenterSet.contains(param.CostCenterCode__c)) || (param.CostCenterCode__c == null && param.PurchaseFamilyCode__c == null ) )  && param.MinAmount__c <= ttc) {
                            if( param.MaxAmount__c == null ){
                                approvalMatrix.add(param);
                            }else if( param.MaxAmount__c >= ttc ){
                                approvalMatrix.add(param);
                            }
                        }
                    }else if (sobjectName.equalsIgnoreCase('Budget__c')) {
                    // Basic Logic: If the amount is between Min and Max in the Matrix, add the approver
                        if (param.MinAmount__c <= ttc && (param.MaxAmount__c == null || param.MaxAmount__c >= ttc)) {
                                approvalMatrix.add(param);
                        }
                    }else if(sobjectName.equalsIgnoreCase('Appel_Offres__c')){
                        // Ensure ttc is not null before comparing
                        Decimal currentAmount = (ttc == null) ? 1 : ttc; 
                        if(param.MinAmount__c <= currentAmount && (param.MaxAmount__c == null || param.MaxAmount__c >= currentAmount)){
                            approvalMatrix.add(param);
                        }
                    }
                }
            }
            //second verif
            if(retry && mapCostCenterByFamillyCode.keyset().size()>0){
                for(string str :mapCostCenterByFamillyCode.keyset()){
                    if(!approvalWithCodeFSet.contains(str)){
                        for(string costCenter :mapCostCenterByFamillyCode.get(str) ){
                            costCenterSet2.add(costCenter);
                        }
                    }
                }
            }
            system.debug('haD&A TECHNOLOGIESa costCenterSet2:'+costCenterSet2);
            for( ApprovalMatrixParameter__c param: approvalMatrixParams){
                System.debug('param : ' + param.Role__c);
                if(param.Role__c == ord.MasterLabel){
                    if(sobjectName.equalsIgnoreCase('Contract__c') || sobjectName.equalsIgnoreCase(EM002_PurchaseOrder.SOBJECT_API_NAME) || sobjectName.equalsIgnoreCase('Invoice__c') ){
                        if(((param.CostCenterCode__c != null && costCenterSet2.contains(param.CostCenterCode__c)) || (param.CostCenterCode__c == null && param.PurchaseFamilyCode__c == null ) )  && param.MinAmount__c <= ttc){

                        //if(costCenterSet2.contains(param.CostCenterCode__c) && param.MinAmount__c <= ttc){
                            //aniss -debut
                            if( param.MaxAmount__c == null ){
                                approvalMatrix.add(param);
                            }else if( param.MaxAmount__c >= ttc ){
                                approvalMatrix.add(param);
                            }
                            //aniss -fin
                        }
                        
                    }
                }
            }
        }        
        System.debug('approvalMatrix : ' + approvalMatrix);
        return approvalMatrix;  
    }
    
    public static void createApprovalHistory(String action,String comment,Id userId,String fieldLookUp,Id recordParentId,WR001_GetApprovalMatrix.Step nextStep){
        ApprovationHistory__c newApp = new ApprovationHistory__c();

        if(nextStep != null){
            String approvalName;        
            if(nextStep.delegatedApprovalName != null){
                approvalName = nextStep.delegatedApprovalName;
            }else{
                approvalName = nextStep.ApprovalName;
            }
            newApp.TECH_NextApprovalName__c = approvalName;
            String sObjectName = ObjectUtils.getObjectApiNameById(recordParentId);
            Id ownerId;
            try{
                List<sObject> objList = (List<sObject>) ObjectUtils.getRecordById(sObjectName, 'Id,OwnerId', new Set<Id>{recordParentId});
                if(objList.size()>0){
                    ownerId = (Id) objList.get(0).get('OwnerId');
                    newApp.TECH_OwnerRecordToApprove__c = ownerId;
                }
            }catch (Exception e){
                System.debug(e.getMessage());
            }
        }

        newApp.Action__c = action;
        newApp.Comment__c = comment;
        newApp.ActionDate__c = datetime.now();
        newApp.User__c =userId;
        if(fieldLookUp.equalsIgnoreCase('Account')){
            newApp.put('Provider__c',recordParentId);
        }else{
            // Check if the field exists before trying to populate it
            if(ObjectUtils.doesFieldExist(newApp, fieldLookUp)) {
                newApp.put(fieldLookUp, recordParentId);
            } else {
                System.debug('⚠️ Warning: No lookup field ' + fieldLookUp + ' found on ApprovationHistory__c');
            }
        }


        insert newApp;            
        
    }
   
}