/** * @description SM001_CreateBonCommandeClassInvocable is a service class for Creation of bon de commande
 */
public without sharing class SM001_CreateBonCommandeClassInvocable {

    // debut farouk
    @InvocableMethod(label='Send Bon de Commande' description='Generates and sends the Order Form from a Purchase Order via a Flow button')
    public static void sendBonCommandeFromFlow(List<Id> poIds) {
        List<PurchaseOrder__c> newPOs = [
            SELECT Id, Status__c, RecordTypeId, CurrencyIsoCode, Supplier__c, OwnerId 
            FROM PurchaseOrder__c 
            WHERE Id IN :poIds
        ];
        
        // Pass directly to the optimized method (no fake oldMap needed)
        createBonCommande(newPOs);
    }

    @AuraEnabled
    public static void sendBonCommandeFromLWC(Id poId) {
        try {
            sendBonCommandeFromFlow(new List<Id>{poId});
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors de la génération : ' + e.getMessage());
        }
    }
    // fin farouk

    public static void createBonCommande(List<PurchaseOrder__c> newPOs) {
        Set<Id> poIds = new Set<Id>();
        Map<Id, PurchaseOrder__c> miseADispositionPoMapToProcess = new Map<Id, PurchaseOrder__c>();
        
        Set<Id> bcIds = new Set<Id>();
        Set<Id> poToUpdate = new Set<Id>();
        Map<String, OrderForm__c> bcToCreate = new Map<String, OrderForm__c>();
        List<PurchasingLine__c> plToUpdate = new List<PurchasingLine__c>();
        List<PurchaseOrder__c> poUpdateList = new List<PurchaseOrder__c>();
        
        for (PurchaseOrder__c po : newPOs) {       
            Boolean isApproved = (po.Status__c == EM002_PurchaseOrder.STATUS_VALIDEE || po.Status__c == 'Transformer en bon de commande');

            if (isApproved) {
                if (po.RecordTypeId == EM002_PurchaseOrder.RT_MISE_A_DISPOSITION) {
                    miseADispositionPoMapToProcess.put(po.Id, po);
                } else {
                    poIds.add(po.Id);
                }
            }
        }
        
        // debut Laila
        if (!miseADispositionPoMapToProcess.isEmpty()) { 
            createBonCommandeCaisse(miseADispositionPoMapToProcess);
        }
        // fin Laila
        else if (!poIds.isEmpty()) { 
            Map<String, List<PurchasingLine__c>> mapPolByPo = EM004_PurchasingLine.getMapByPoAndProviderIds(poIds);
            
            for (String key : mapPolByPo.keySet()) {
                Double amountTTC = 0, amountHT = 0, amountTVA = 0;
                Decimal quantity = 0;
                
                for (PurchasingLine__c pl : mapPolByPo.get(key)) {
                    if (pl.TTCAmount__c != null) amountTTC += pl.TTCAmount__c;
                    if (pl.HTAmount__c != null) amountHT += pl.HTAmount__c;
                    if (pl.Quantity__c != null) quantity += pl.Quantity__c; 
                    if (pl.VATAmount__c != null) amountTVA += pl.VATAmount__c;
                }
                
                if (!mapPolByPo.get(key).isEmpty()) {
                    PurchasingLine__c pol = mapPolByPo.get(key).get(0);
                    OrderForm__c orderf = new OrderForm__c(
                        RecordTypeId = EM005_OrderForm.RT_BON_COMMANDE,
                        PurshaseOrder__c = pol.PurchaseOrder__c,
                        CurrencyIsoCode = pol.CurrencyIsoCode,
                        Provider__c = pol.Supplier__c != null ? pol.Supplier__c : pol.PurchaseOrder__r.Supplier__c,
                        Status__c = 'Envoyé',
                        TotalCostHT__c = amountHT,
                        TotalCostTTC__c = amountTTC,
                        TotalCostVAT__c = amountTVA,
                        TotalQuantity__c = quantity,
                        OrderFormOwner__c = pol.PurchaseOrder__r.OwnerId,
                        TECH_Locked__c = true
                    );
                    
                    poToUpdate.add(pol.PurchaseOrder__c);
                    bcToCreate.put(key, orderf);
                }
            }
            
            if (!bcToCreate.isEmpty()) {
                insert bcToCreate.values();
            }

            if (!poToUpdate.isEmpty()) {
                for (Id poId : poToUpdate) {
                    poUpdateList.add(new PurchaseOrder__c(Id = poId, Status__c = EM002_PurchaseOrder.STATUS_TRANSFORME_BON_COMMANDE));
                }
                ObjectUtils.updateByPassingValidation(poUpdateList);
            }
            
            for (OrderForm__c orderForm : bcToCreate.values()) {
                bcIds.add(orderForm.Id);
            }
            
            for (String key : mapPolByPo.keySet()) {
                for (PurchasingLine__c pol : mapPolByPo.get(key)) {
                    if (bcToCreate.containsKey(key)) {
                        pol.OrderForm__c = bcToCreate.get(key).Id;
                        plToUpdate.add(pol);
                    }
                }
            }
            
            if (!plToUpdate.isEmpty()) {
                ObjectUtils.updateByPassingValidation(plToUpdate);
            }
            if (!bcIds.isEmpty()) {
                generateBonCommande(bcIds);
            }
        }
    }
        
    @TestVisible 
    @Future(callout=true)
    private static void generateBonCommande(Set<Id> bcIds) {
        Map<ID, OrderForm__c> mapOrderForm = new Map<ID, OrderForm__c>(DM005_OrderForm.getListByIds(bcIds));
        Map<String, String> mapCountryWideEmail = EM032_OrganizationEmailSettingsMdt.getMapCountryEmail();
        Map<String, Id> mapDisplayNameAdressId = EM024_OrgWideEmailAddress.getMapDisplayNameAdressId(new Set<String>(mapCountryWideEmail.values()));
        
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        List<FeedItem> postsList = new List<FeedItem>();
        
        for (ID bcId : mapOrderForm.keySet()) {
            OrderForm__c orderForm = mapOrderForm.get(bcId);
            
            ContentVersion cv = Utility.saveVFPageToDocument(bcId, 'VF001_BonCommande', 'BonCommande');
            
            Messaging.Emailfileattachment attachement = new Messaging.Emailfileattachment();
            attachement.setFileName(cv.Title);
            attachement.setBody(cv.VersionData);
            
            List<String> supplierEmails = new List<String>();
            if (!String.isBlank(orderForm.Provider__r.EmailPrincipale__c)) {
                supplierEmails.add(orderForm.Provider__r.EmailPrincipale__c);
            }
            if (!String.isBlank(orderForm.Provider__r.EmailsSecondaires__c)) {
                supplierEmails.addAll(orderForm.Provider__r.EmailsSecondaires__c.split(';'));
            }
            
            // Loop backwards to safely remove invalid emails without skipping indexes
            for (Integer i = supplierEmails.size() - 1; i >= 0; i--) {
                if (!Utility.validateEmail(supplierEmails.get(i))) {
                    supplierEmails.remove(i);
                }
            }
            
            if (!supplierEmails.isEmpty()) {
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                String poCountry = orderForm.PurshaseOrder__r.Country__c;
                
                if (mapCountryWideEmail.containsKey(poCountry) && mapDisplayNameAdressId.containsKey(mapCountryWideEmail.get(poCountry))) {
                    mail.setOrgWideEmailAddressId(mapDisplayNameAdressId.get(mapCountryWideEmail.get(poCountry)));
                }
                
                mail.setToAddresses(supplierEmails);
                mail.setCcAddresses(new List<String>{orderForm.PurshaseOrder__r.Owner.Email});
                mail.setSubject('Bon de commande');
                mail.setPlainTextBody('Body');
                mail.setFileAttachments(new List<Messaging.Emailfileattachment> {attachement});
                emailList.add(mail);
                
                FeedItem post = new FeedItem(
                    ParentId = orderForm.Provider__c,
                    Body = 'Le mail a été envoyé à votre boite(s) email(s) : ' + String.join(supplierEmails, ', ') + '\nLe bon de commande pour la commande : ' + orderForm.Name,
                    Title = orderForm.Name,
                    LinkUrl = URL.getSalesforceBaseUrl().toExternalForm() + '/' + orderForm.Id
                );
                postsList.add(post);
            }
        }
        
        try {
            if (!emailList.isEmpty()) {
                Messaging.sendEmail(emailList);
                insert postsList;
            }
        } catch (System.EmailException e) {
            // Fail silently if limits are hit
        }
    }

    public static void createBonCommandeCaisse(Map<Id, PurchaseOrder__c> miseADispositionPoMapToProcess) {
        Set<Id> bcCaisseIds = new Set<Id>();
        Set<Id> poToUpdate = new Set<Id>();
        Map<String, OrderForm__c> bcCaisseToCreate = new Map<String, OrderForm__c>();
        List<PurchasingLine__c> plToUpdate = new List<PurchasingLine__c>();
        List<PurchaseOrder__c> poUpdateList = new List<PurchaseOrder__c>();
        Map<String, List<PurchasingLine__c>> mapPolByPo = EM004_PurchasingLine.getMapByPoAndProviderIds(miseADispositionPoMapToProcess.keySet());

        for (Id daId : miseADispositionPoMapToProcess.keySet()) {
            for (String key : mapPolByPo.keySet()) {
                Double amountTTC = 0, amountHT = 0, amountTVA = 0;
                Decimal quantity = 0;
                
                for (PurchasingLine__c pl : mapPolByPo.get(key)) {
                    if (pl.TTCAmount__c != null) amountTTC += pl.TTCAmount__c;
                    if (pl.HTAmount__c != null) amountHT += pl.HTAmount__c;
                    if (pl.Quantity__c != null) quantity += pl.Quantity__c; 
                    if (pl.VATAmount__c != null) amountTVA += pl.VATAmount__c;
                }
                
                if (!mapPolByPo.get(key).isEmpty()) {
                    PurchasingLine__c pol = mapPolByPo.get(key).get(0);
                    OrderForm__c orderf = new OrderForm__c(
                        PurshaseOrder__c = daId,
                        TotalCostHT__c = amountHT,
                        TotalCostVAT__c = amountTVA,
                        TotalQuantity__c = quantity,
                        RecordTypeId = EM005_OrderForm.RT_BON_COMMANDE_CAISSE,
                        CurrencyIsoCode = miseADispositionPoMapToProcess.get(daId).CurrencyIsoCode,
                        Provider__c = miseADispositionPoMapToProcess.get(daId).Supplier__c,
                        Status__c = EM005_OrderForm.STATUS_SEND,
                        OrderFormOwner__c = miseADispositionPoMapToProcess.get(daId).OwnerId,
                        TECH_Locked__c = true,
                        TotalCostTTC__c = mapPolByPo.get(key)[0].TTCAmount__c
                    );
                    
                    bcCaisseToCreate.put(key, orderf);
                    poToUpdate.add(daId);
                }
            }
        }
        
        if (!bcCaisseToCreate.isEmpty()) {
            insert bcCaisseToCreate.values();
        }

        if (!poToUpdate.isEmpty()) {
            for (Id poId : poToUpdate) {
                poUpdateList.add(new PurchaseOrder__c(Id = poId, Status__c = EM002_PurchaseOrder.STATUS_TRANSFORME_BON_COMMANDE));
            }
            ObjectUtils.updateByPassingValidation(poUpdateList);
        }    
        
        for (OrderForm__c orderForm : bcCaisseToCreate.values()) {
            bcCaisseIds.add(orderForm.Id);
        }
       
        for (String key : mapPolByPo.keySet()) {
            for (PurchasingLine__c pol : mapPolByPo.get(key)) {
                if (bcCaisseToCreate.containsKey(key)) {
                    pol.OrderForm__c = bcCaisseToCreate.get(key).Id;
                    plToUpdate.add(pol);
                }
            }
        }
        
        if (!plToUpdate.isEmpty()) {
            ObjectUtils.updateByPassingValidation(plToUpdate);
        }
        
        if (!bcCaisseToCreate.isEmpty()) {
            generateBonCommande(bcCaisseIds);
        } 
    }
}