/** 
* @author D&A TECHNOLOGIES
* @description SM001_CreateBonCommande is a service class for Creation of bon de commande
*/
public without sharing class SM001_CreateBonCommande {
    public static void createBonCommande(list<PurchaseOrder__c> newPO, map<Id,PurchaseOrder__c> oldMap){
        set<Id> poIds = new Set<iD>();

        Map<Id , PurchaseOrder__c> miseADispositionPoMapToProcess =  new Map<Id , PurchaseOrder__c>();
        Set<Id> bcCaisseIds = new Set<Id>();
        
        Set<Id> bcIds = new Set<Id>();
        set<Id> poToUpdate = new Set<Id>();
        map<String,OrderForm__c> bcToCreate = new map<String,OrderForm__c>();
        map<String,OrderForm__c> bcCaisseToCreate = new map<String,OrderForm__c>();
        list<PurchasingLine__c> plToUpdate = new list<PurchasingLine__c>();
        list<PurchaseOrder__c> poUpdate = new list<PurchaseOrder__c>();
        for (PurchaseOrder__c po: newPO) {       
            System.debug('oldMap.get(po.Id).status__c '+oldMap.get(po.Id).status__c);
            System.debug('newPO '+newPO);
            System.debug('po.Status__c '+po.Status__c);
            
            // Check if the status has changed to a "Valid" state (either signal)
            Boolean isApproved = (po.Status__c == EM002_PurchaseOrder.STATUS_VALIDEE || po.Status__c == 'Transformer en bon de commande');
            Boolean statusChanged = (oldMap != null && oldMap.get(po.Id) != null && po.status__c != oldMap.get(po.Id).status__c);

            if(statusChanged && isApproved) {
                if(po.RecordTypeId == EM002_PurchaseOrder.RT_MISE_A_DISPOSITION) {
                    System.debug(' po RT_MISE_A_DISPOSITION');             
                    miseADispositionPoMapToProcess.put( po.Id , po );
                } else {
                    poIds.add(po.Id);
                }
            }

        }
        System.debug('poIds size'+poIds.size());
        // debut Laila
        if(miseADispositionPoMapToProcess.size() > 0 ){ 
            createBonCommandeCaisse(miseADispositionPoMapToProcess);
        }
        // fin Laila
        else if(poIds.size()>0){ 
            System.debug('poIds.size()>0'+poIds);
        Map<String,list<PurchasingLine__c>> mapPolByPo = EM004_PurchasingLine.getMapByPoAndProviderIds(poIds);
        for(String key:mapPolByPo.keySet() ){
            Double amountTTC  = 0;
            Double amountHT = 0;
            Double amountTVA = 0;
            Decimal quantity = 0;
            for(PurchasingLine__c pl:mapPolByPo.get(key)){
                if(pl.TTCAmount__c != null){
                    amountTTC += pl.TTCAmount__c;
                }
                if(pl.HTAmount__c != null){
                    amountHT += pl.HTAmount__c;
                }
                if(pl.Quantity__c != null){
                    quantity += pl.Quantity__c; 
                }
                if(pl.VATAmount__c != null){
                    amountTVA += pl.VATAmount__c;
                }
            }
            if(mapPolByPo.get(key).size()>0){
                //Mapping des champs DA,Fournisseur,etc.. => BC
                PurchasingLine__c pol = mapPolByPo.get(key).get(0);
                OrderForm__c orderf = new OrderForm__c();
                orderf.RecordTypeId =  EM005_OrderForm.RT_BON_COMMANDE;

                orderf.PurshaseOrder__c = pol.PurchaseOrder__c;
                //debut-aniss
                orderf.CurrencyIsoCode = pol.CurrencyIsoCode;
                //end
                if(pol.Supplier__c != null){
                    orderf.Provider__c = pol.Supplier__c;
                }else{
                    orderf.Provider__c =  pol.PurchaseOrder__r.Supplier__c;
                }
                orderf.Status__c = 'Envoyé';
                orderf.TotalCostHT__c = amountHT;
                orderf.TotalCostTTC__c = amountTTC;
                orderf.TotalCostVAT__c = amountTVA;
                orderf.TotalQuantity__c = quantity;
                orderf.TotalQuantity__c = quantity;
                orderf.OrderFormOwner__c = pol.PurchaseOrder__r.OwnerId;
                orderf.TECH_Locked__c = true;
                poToUpdate.add(pol.PurchaseOrder__c);
                bcToCreate.put(key,orderf);
            }
        }
        if(bcToCreate.values().size()>0){
            insert bcToCreate.values();
        }

        if(poToUpdate.size()>0){
            for(id poId :poToUpdate ){
                PurchaseOrder__c po = new PurchaseOrder__c();
                po.Id= poId;
                po.Status__c = EM002_PurchaseOrder.STATUS_TRANSFORME_BON_COMMANDE;
                poUpdate.add(po);
            }
            
        }
        if(poUpdate.size()>0){
            ObjectUtils.updateByPassingValidation(poUpdate);
        }
        
        for(OrderForm__c orderForm : bcToCreate.values()){
            bcIds.add(orderForm.Id);
        }

        
        for(String key:mapPolByPo.keySet()){
            for(PurchasingLine__c pol : mapPolByPo.get(key)){
                if(bcToCreate.get(key) != null){
                    pol.OrderForm__c = bcToCreate.get(key).Id;
                    plToUpdate.add(pol);
                }
            }
        }
        if(plToUpdate != null && plToUpdate.size()>0){
            ObjectUtils.updateByPassingValidation(plToUpdate);
        }
        if(bcIds.size() > 0)
            generateBonCommande(bcIds);


        
    }
        
    }
    @TestVisible //in order to make this private method visible for my test class SM001_CreateBonCommandeTest (Ismail Kartit 23/07/2020)
    @Future(callout=true)
    private static void generateBonCommande(Set<Id> bcIds){
        
        Map<ID, OrderForm__c> mapOrderForm = new Map<ID, OrderForm__c>( DM005_OrderForm.getListByIds(bcIds) );
        Map<String, String> mapCountryWideEmail = EM032_OrganizationEmailSettingsMdt.getMapCountryEmail();
        Map<String, Id> mapDisplayNameAdressId = EM024_OrgWideEmailAddress.getMapDisplayNameAdressId(new Set<String>(mapCountryWideEmail.values()));
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        List<FeedItem> postsList = new List<FeedItem>();
        
        for(ID bcId : mapOrderForm.keySet()){
            OrderForm__c orderForm = mapOrderForm.get(bcId);
            
            //Generate and attach vf to Order form record
            ContentVersion cv = Utility.saveVFPageToDocument(bcId, 'VF001_BonCommande', 'BonCommande');
            System.debug('CV : ' + cv);
            
            //create attachement from vf
            Messaging.Emailfileattachment attachement = new Messaging.Emailfileattachment();
            attachement.setFileName(cv.Title);
            attachement.setBody(cv.VersionData);
            
            //Send Email to Supplier
            List<String> supplierEmails = new List<String>();
            String emailPrincipale = orderForm.Provider__r.EmailPrincipale__c;
            String emailsSecondaires = orderForm.Provider__r.EmailsSecondaires__c;
            
            if( !String.isBlank(emailPrincipale) ){
                supplierEmails.add(emailPrincipale);
            }
            if( !String.isBlank(emailsSecondaires) ){
                List<String> secondaires = emailsSecondaires.split(';');
                supplierEmails.addAll(secondaires);
            }
            for (Integer i = 0; i < supplierEmails.size(); i++) {
                if(!Utility.validateEmail(supplierEmails.get(i))){
                    supplierEmails.remove(i);
                }
                
            }
            
            if(supplierEmails.size() > 0){
                
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                System.debug('################# BEFORE IF');
                if(mapCountryWideEmail.containsKey(orderForm.PurshaseOrder__r.Country__c) && mapDisplayNameAdressId.containsKey(mapCountryWideEmail.get(orderForm.PurshaseOrder__r.Country__c)) ){
                    String wideAddressDisplayName = mapCountryWideEmail.get(orderForm.PurshaseOrder__r.Country__c);
                    Id emailId = mapDisplayNameAdressId.get(wideAddressDisplayName);
                    mail.setOrgWideEmailAddressId(emailId);
                }
                System.debug('################# AFTER IF');
                mail.setToAddresses( supplierEmails );
                mail.setCcAddresses( new List<String>{orderForm.PurshaseOrder__r.Owner.Email} );
                mail.setSubject('Bon de commande');
                mail.setPlainTextBody('Body');
                mail.setFileAttachments(new List<Messaging.Emailfileattachment> {attachement});
                emailList.add(mail);
                
                String fullFileURL = URL.getSalesforceBaseUrl().toExternalForm()+'/'+ orderForm.Id;
                
                FeedItem post = new FeedItem();
                post.ParentId = orderForm.Provider__c;
                String body = 'Le mail a été envoyé à votre boite(s) email(s) : ' + supplierEmails.toString() + '\n';
                body += 'Le bon de commande pour la commande : ' + orderForm.Name;
                post.Body = body;
                post.Title = orderForm.Name;
                post.LinkUrl = fullFileURL;
                postsList.add(post);
                
            }
        }
        /*if(emailList.size() > 0){
            Messaging.sendEmail(emailList);
            insert postsList;
        }*/
        // Dans SM001_CreateBonCommande.generateBonCommande
        try {
            if (!emailList.isEmpty()) {
                Messaging.sendEmail(emailList);
            }
        } catch (System.EmailException e) {
            System.debug('L\'email n\'a pas pu être envoyé (limite atteinte), mais le fichier sera conservé. Erreur : ' + e.getMessage());
        }
    }
    /**
     * @author D&A TECHNOLOGIES
     * @date Création 03/11/2020
     * @description create order form for BonCommandeCaisse
     */
    public static void createBonCommandeCaisse(Map<Id , PurchaseOrder__c> miseADispositionPoMapToProcess){
        Set<Id> bcCaisseIds = new Set<Id>();
        set<Id> poToUpdate = new Set<Id>();
        map<String,OrderForm__c> bcCaisseToCreate = new map<String,OrderForm__c>();
        list<PurchasingLine__c> plToUpdate = new list<PurchasingLine__c>();
        list<PurchaseOrder__c> poUpdate = new list<PurchaseOrder__c>();
        Map<String,list<PurchasingLine__c>> mapPolByPo = EM004_PurchasingLine.getMapByPoAndProviderIds(miseADispositionPoMapToProcess.KeySet());

        for(Id daId: miseADispositionPoMapToProcess.keyset()){
           // String key = String.valueOf(daId) + String.valueOf(miseADispositionPoMapToProcess.get(daId).Supplier__c);
            for(String key:mapPolByPo.keySet() ){
                Double amountTTC  = 0;
                Double amountHT = 0;
                Double amountTVA = 0;
                Decimal quantity = 0;
                for(PurchasingLine__c pl:mapPolByPo.get(key)){
                    if(pl.TTCAmount__c != null){
                        amountTTC += pl.TTCAmount__c;
                    }
                    if(pl.HTAmount__c != null){
                        amountHT += pl.HTAmount__c;
                    }
                    if(pl.Quantity__c != null){
                        quantity += pl.Quantity__c; 
                    }
                    if(pl.VATAmount__c != null){
                        amountTVA += pl.VATAmount__c;
                    }
                }
                if(mapPolByPo.get(key).size()>0){
                    //Mapping des champs DA,Fournisseur,etc.. => BC
                    PurchasingLine__c pol = mapPolByPo.get(key).get(0);
                    OrderForm__c orderf = new OrderForm__c();    
                    orderf.PurshaseOrder__c = pol.PurchaseOrder__c;
  
                    orderf.TotalCostHT__c = amountHT;
                    orderf.TotalCostTTC__c = amountTTC;
                    orderf.TotalCostVAT__c = amountTVA;
                    orderf.TotalQuantity__c = quantity;
                    orderf.RecordTypeId =  EM005_OrderForm.RT_BON_COMMANDE_CAISSE;
                    orderf.CurrencyIsoCode = miseADispositionPoMapToProcess.get(daId).CurrencyIsoCode;
                    orderf.Provider__c = miseADispositionPoMapToProcess.get(daId).Supplier__c;
                    orderf.Status__c = EM005_OrderForm.STATUS_SEND;
                    orderf.OrderFormOwner__c = miseADispositionPoMapToProcess.get(daId).OwnerId;
                    orderf.PurshaseOrder__c = daId;
                    orderf.TECH_Locked__c = true;
                    orderf.TotalCostTTC__c = mapPolByPo.get(key)[0].TTCAmount__c;
                    bcCaisseToCreate.put(key , orderf);
                    poToUpdate.add(daId);

        }}}
        System.debug('bcCaisseToCreate'+bcCaisseToCreate);
        if(bcCaisseToCreate.values().size()>0){
            System.debug('bcCaisseToCreate insert'+bcCaisseToCreate);
            insert bcCaisseToCreate.values();
        }
        if(poToUpdate.size()>0){
            for(id poId :poToUpdate ){
                PurchaseOrder__c po = new PurchaseOrder__c();
                po.Id= poId;
                po.Status__c = EM002_PurchaseOrder.STATUS_TRANSFORME_BON_COMMANDE;
                poUpdate.add(po);
            }
            
        }
        if(poUpdate.size()>0){
            ObjectUtils.updateByPassingValidation(poUpdate);
        }    
        for(OrderForm__c orderForm : bcCaisseToCreate.values()){
            bcCaisseIds.add(orderForm.Id);
        }
       
        for(String key:mapPolByPo.keySet()){
            for(PurchasingLine__c pol : mapPolByPo.get(key)){
                if(bcCaisseToCreate.get(key) != null){
                    pol.OrderForm__c = bcCaisseToCreate.get(key).Id;
                    plToUpdate.add(pol);
                }
            }
        }
        if(plToUpdate != null && plToUpdate.size()>0){
            ObjectUtils.updateByPassingValidation(plToUpdate);
        }
        
        if(bcCaisseToCreate.size() > 0 ){
            generateBonCommande(bcCaisseIds);

        } 
    }

}